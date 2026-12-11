# Search for instances as Agda 2.8.0 does

agx solved a relevant instance argument at the moment it inserted it. A goal
whose type was still a metavariable, a local candidate with an unsolved index,
or a second candidate that only a later argument would rule out made the
search fail or refuse the program. Candidates with instance or irrelevant
parameters were refused when declared, so recursive instances such as
`eqList : {{Eq A}} → Eq (List A)` could not be written, and the feature cases
of the instance-arguments chapter accepted nothing.

## Decision

Relevant instance goals follow the algorithm of the user manual's "Instance
resolution" section and of `Agda/TypeChecking/InstanceArguments.hs`:

- The goal `{Γ} → C vs` is searched under its hidden binders, and the found
  term is abstracted over them (`insidePi`).
- The candidates are the instance variables of the context, the scoped
  (`let`, `where`, and private local) instances, and the global instances
  registered for `C` that are visible. With `--no-qualified-instances` a
  global instance must be in scope under its unqualified name.
- Each candidate is applied to fresh metavariables for its hidden arguments
  and its result compared with the goal inside `Core.trial`, which rolls back
  every assignment, new metavariable, and postponed equation. A definite
  mismatch discards the candidate (`checkCandidateForMeta`).
- The overlap pragmas `OVERLAPPABLE`, `OVERLAPPING`, `OVERLAPS`, and
  `INCOHERENT` follow `resolveInstanceOverlap`, including guards and sinking
  incoherent global candidates. Overlap is resolved only when every surviving
  comparison succeeded without postponed equations, which stands in for
  Agda's `overlapOk`.
- A sole survivor is committed; its instance arguments are searched for in
  turn at depth + 1. Several survivors postpone the search. A postponed search
  is retried with the other obligations of the declaration and is an error
  ("unsolved instance constraint") when the declaration is finished, matching
  Agda's `UnsolvedConstraints`. No candidate at all is an immediate error.
- Within an application, search waits until the whole application has been
  checked against its type, as `postponeInstanceConstraints` does around
  `checkApplication`. Otherwise `pretty (1 ∷ [])` would commit to the more
  specific `pretty-list` for the goal `Pretty ?A` before the argument fixes
  `?A`, and recurse without end.
- A search deeper than `--instance-search-depth` (500 by default) fails with
  "instance search depth exhausted", Agda's `InstanceSearchDepthExhausted`.
  Each step of the search is also charged to the shared step budget.
- An instance metavariable that unification solves before its search runs
  is still searched for, and the found instance must equal the solution, as
  `findInstance` compares them with `equalTerm`. Skipping the search had
  accepted `bar = foo refl` for `foo : {{c : C 0}} → c ≡ c0 → Nat` without
  any instance; pinned Agda reports `InstanceNoCandidate`, and
  `UnequalTerms` when the only instance is another postulate.
- An instance metavariable is not an ordinary typed obligation: settling
  obligations would otherwise eta-expand it when its type is a record.
- An instance whose type takes an explicit argument, or ends in a variable or
  a sort, is not registered. Agda only warns (`InstanceWithExplicitArg`,
  `WrongInstanceDeclaration`) and never uses it.
- Postulates may be instances (`postulate instance` and `instance` inside a
  postulate block), named or anonymous, and are registered as they are
  declared. A pragma may stand in a postulate block, as Agda's
  `OverlapLocal1` and `OverlapDupe` place overlap pragmas there. A
  top-level instance signature may be defined after its block.
- An instance argument still waiting when a signature with generalizable
  variables is generalized is searched once they are bound (see below).

With `--backtracking-instance-search` (or its alias
`--overlapping-instances`), each instance argument of a candidate is
searched for inside the candidate's trial, as Agda's `implicitArgs` does
when it does not postpone: a failed search discards the candidate, a found
one is assigned, and a waiting one keeps it. `Core.trial` therefore nests:
an inner trial that commits hands its assignments to the outer one, which
can still undo them. The elaboration obligations recorded by those searches
are restored after the trial. An exhausted depth is a hard failure there,
as Agda's `HellNo`, and not a discarded candidate.

## Irrelevant goals and instance fields

A second step moved irrelevant goals to the same search, outside signatures
that are being generalized:

- Any surviving candidate serves an irrelevant goal, as in Agda's
  `dropSameCandidates`. A goal asked for in an irrelevant position
  (`e.erasing > 0`) is irrelevant too, as its metavariable is in Agda.
- Instance fields of context variables whose type is an eta record, and
  recursively of their record fields, are candidates (`instanceFields`).
  Let-bound slots are not context variables and are skipped. A variable
  whose type is still a metavariable makes the search wait, as Agda's
  `patternViolation` there does.
- Candidates after the first that give a definitionally equal solution, or
  are incoherent, are dropped while they last. A solution that still
  mentions a metavariable made by the comparison is not compared.
- A function application stuck on a variable is a class, as Agda's
  `getOutputTypeName` reads it; one stuck on a metavariable waits.
- A local instance may take relevant instance arguments, which the search
  fills when it uses the candidate.

## Erased goals in generalized signatures

The earlier resolution of erased goals inside generalized signatures is
gone. It let the global `ready : {n} → Ready (suc n)` fit `Ready m` by
solving the generalizable `m := suc ?n`, so `g : P m → ℕ` was accepted;
pinned Agda reports `No instance of type Ready m was found in scope`. Its
queue of erased goals was also never filled, and a parameterized local
candidate was compared against rigid variables, refusing `local : {j} →
Fresh (suc j)` for `Fresh 7`, which Agda accepts.

Such a goal now joins the same search, deferred: it is not attempted while
the signature is generalized, and afterwards a comparison that waits on a
generalizable variable, now a frozen metavariable standing for a bound
one, counts as a mismatch. Among the survivors of an irrelevant goal, one
that fits outright is preferred to one whose comparison waits. The fixture
`rejected/instances/generalized_erased_goal.agda` records Agda's rejection.

The earlier note follows, for the record of why deferral is needed:
within a signature that is being generalized the earlier resolution stays:
there the generalizable variables are still metavariables, and a candidate
for `NonZero m` would fit `NonZero ?n` by unifying `m` with `n`, which
`Data.Nat.DivMod` showed. Agda searches only after generalization
(`computeGeneralization` runs under `postponeInstanceConstraints`).

Corpus at `0418b737`, before and after: 950 and 954 of 2,919 modules
accepted, with none lost. The standard library gains `Data.Nat.LCM`,
`Data.Nat.PseudoRandom.LCG`, `Data.Nat.Combinatorics`, and its
`Specification`.

Pinned Agda accepts `where instance _ = derive n` with two local `Raw`
candidates for an irrelevant goal and reports the depth for two mutually
recursive local instances; the unit tests now expect both.

## Evidence

- Feature cases `ch38_instancearguments`: `ex02_it` and `ex17_incoherent` are
  now accepted, and every reject case is still rejected, now for Agda's
  reasons (`ex03` no candidate, `ex07` depth, `ex16` ambiguity). Most other
  accept cases wait for `open R {{...}}` and constructor instances, which the
  compatibility lane B implements.
- Pinned Agda 2.8.0 agreed with agx on probes for a postponed `it`, recursive
  `Eq (List Nat)`, ambiguity between two `Eq Nat`, `OVERLAPPABLE`, and
  `--no-qualified-instances`.
- Corpus at `b18c1893`, before and after: 943 and 948 of 2,919 modules
  accepted, with none lost. The standard library gains
  `Data.List.NonEmpty.Instances`, `Data.Maybe.Instances`, and the `Reader`,
  `State`, and `Writer` monad `Instances` modules.

## Overlapping instance fields

An `overlap` instance field marks its projection `Field_overlap` in the
session's overlap table. When every surviving candidate comes from such a
field, the first is chosen, Agda's `FieldOverlap` rule; otherwise the
fields take part as ordinary candidates. Only instance fields can be marked.
Pinned Agda accepts `x == fromNat 3` with `Ord` and `Num` both carrying an
`overlap {{eqA}} : Eq A` and rejects it without `overlap`.

## Omitted instance fields and early registration

A record expression and a definition by copatterns may leave out an
instance field; instance search supplies it, as the record-types chapter
of the manual describes for `EqNat`, `OrdNat`, and `NumNat`. A copattern
definition installs the found term as the field's function. A signature in
a top-level instance block registers its instance when it is declared, as
Agda's does, so a later definition of the same block can use it; anonymous
global instances are registered as well. As pinned Agda shows, an
anonymous instance is a candidate only in its own module: importing the
module, opened or not, does not bring it, under either value of
`--qualified-instances`.

## Copatterns through opened classes

A clause head may name what `open R {{...}}` made of a field, applied to the
defined instance in instance braces or after it with a dot:
`mempty {{ListMonoid}} = []` and `defaultNat .default = 6`. As in Agda, the
head is read as a copattern of the field the name was made from. With
compatibility lane B's instance application and constructor instances
(2f60819c), the instance-arguments feature cases accept 11 of 12; the
remaining one, `ex06_recursive_instances`, fails termination checking of
`eqList`, whose recursive call goes through instance search and a
projection.

## Record instance constructors and the literal classes

`instance constructor c` in a record declaration registers the record's
constructor as an instance, as `Agda.Builtin.Unit` does for `tt`; until
then no goal `⊤` had a candidate, which held back every literal whose
`Constraint` reduces to `⊤`. The embedded `Agda.Builtin.FromNat`,
`FromNeg`, and `FromString` are now Agda's own text: the overloaded
function is what `open Number {{...}} public using (fromNat)` makes of the
field, so an instance can define it by a copattern, as agda2hs's
`iIsStringAgdaString .fromString s = s` does. The literal-overloading
feature cases accept 3 more, and the agda2hs conformance case moves on to
a natural literal beyond the supported range.

## Irrelevant goals that conversion solved

An irrelevant instance argument was applied as a bare `Core.erased`, and
its search ran on a metavariable that nothing else mentioned, so the
search result was never compared with anything. Pinned Agda creates the
metavariable in the application, lets `compareIrrelevant` assign it from
a checked witness, and `findInstance` then compares the solution with the
found instance at the goal's type. It rejects `bar b = foo b` for
`foo : .{{c : C 0}} → Box (C 0) c → Nat` and `b : Box (C 0) c1` with
`c1 != i of type C 0`, and with two instances `i1 i2` and
`b : Box (C 0) i2` with `i2 != i1`: the first candidate serves an
irrelevant goal and is compared afterwards. agx accepted both.

The irrelevant argument is now `Core.erased` applied to its metavariable,
marked as an irrelevant goal, as an irrelevant implicit argument already
was; conversion can assign it through `reuse_erased_evidence`. The search
compares its result with any solution unless the goal is a proposition,
whose proofs Agda compares as equal (`compareIrrelevant` on a `Prop`
sort). The fixture `rejected/instances/irrelevant_solved_goal.agda`
records the rejection.

## Termination through found instances

`_==_ {{eqList}} (x ∷ xs) (y ∷ ys) = (x == y) && (xs == ys)` failed
termination checking. Agda's clause body holds the instance the search
found, `eqList {A} {{eqA}}`, and `xs == ys` is `eqList .== xs ys`; the
clauses of a definition by copatterns are clauses of that definition, so
the call compares `.== xs ys` with `.== (x ∷ xs) (y ∷ ys)` and decreases.
agx lost each step:

- The instance metavariable's solution is a value, in which `eqList` was
  already unfolded to the record constructor. Search now keeps the term it
  found for a metavariable it assigned outside any trial
  (`instance_terms`, over the metavariable's bound slots), and the
  termination checker reads that term in place of the metavariable.
- What `open Eq {{...}}` made of a field was an ordinary function to the
  checker. A definition with a projection site now eliminates its record
  argument by that field, as the projection does.
- A definition by copatterns of an eta record is the constructor applied
  to the functions of its fields. These are now recorded
  (`copattern_fields`), and a projection of a call to the definition is a
  call to the field's function with the arguments before and after the
  projection, as for a lazy record's copattern tree. A failure is reported
  for the definition, as Agda names it.

A record expression is not a definition by copatterns: with
`eqList = record { _==_ = go }`, `xs == ys` in `go` calls `eqList`, which
does not decrease, and pinned Agda and agx both reject it. Pinned Agda
agrees with agx on eleven probes, among them `ys == xs` and
`(x ∷ xs) == (y ∷ ys)` (rejected), `(y ∷ ys) == xs` and an explicit
`_==_ {{eqList}} xs ys` (accepted), and two fields whose clauses call each
other. The feature cases `ch38/ex06_recursive_instances` and
`ch18/ex02_number_class` are now accepted, as Agda accepts them.

## Agda's wording

The diagnostics now use Agda's text. No candidate is `No instance of type
Default Nat was found in scope.` (`InstanceNoCandidate`); a search still
waiting when the declaration ends is `Failed to solve the following
constraints: Resolve instance argument of type C Int Int; candidates CaI,
CIa` (`UnsolvedConstraints`, whose candidate list agx gives on one line);
and a found instance that differs from the solution is `c1 != i of type
C 0` (`UnequalTerms`), the solution first. A metavariable that stands for
a generalizable variable is shown by the variable's name, so the
generalized goal reads `Ready m`, as in Agda, instead of `Ready _0`.

## The instance keyword on a field

`field instance p : P` was refused as "expected a field signature". Pinned
Agda reads it as an ordinary explicit field whose projection is declared
an instance: the constructor takes `p` explicitly, a local `{{Q}}` is no
candidate for `P` (`it` fails with `InstanceNoCandidate`), and
`where open Q q` makes the copy `p : P` an instance. agx now accepts the
declaration and records the projection (`instance_projections`). The
projection itself takes the record explicitly, so it is never a candidate;
applying the record module, where Agda's copy becomes one, is refused as
unsupported until instances in applied modules are. `ch09/ex40` is
accepted.

## Waiting instance arguments in generalized signatures

A relevant instance argument whose search still waited when a signature
was generalized was refused as unsupported. Agda checks the signature
under `postponeInstanceConstraints` and searches once the generalizable
variables are bound. It does not make the argument a hidden one: in
`Issue3358`, `x ∙ x` for a generalizable `G : Group` takes the instance
field `IsG` of the bound `G`, and `Eq A` for a generalizable `A` is
`InstanceNoCandidate` (`No instance of type Eq A was found in scope.`).

Such an argument is now deferred like an irrelevant one. When the
signature is generalized, after its variables' metavariables are frozen
and before the remaining metavariables are made to take them, it is
searched with those metavariables standing for bound variables
(`bound_generalized`): their instance fields are candidates, as
`instanceFields` makes those of context variables, and a frozen
metavariable in a type is known rather than awaited. The solution
mentions the frozen metavariable, which generalization then binds.
`idem : (x : [ G ]) → (x ∙ x) ≡ x` applied to a concrete group computes
with that group's operation, as in pinned Agda. A variable another
one's type brings is shown by its own name, `Ord A` rather than
`Ord xs.A`, as Agda shows it.

## Evidence for the second round

Corpus at `bd4758d0`, before and after the round (irrelevant goals,
termination, wording, instance fields, and generalization): 1,367 and
1,369 of 2,919 modules accepted, with none lost; `Categories.Theory.Lawvere`
and its `Instance.Identity` no longer time out. An intermediate run lost
14 standard-library modules from `Data.Nat.GCD` on: the rewrite in
`GCD-/` looked for `m * c / c` whose irrelevant instance now carried other
evidence. The rewrite abstraction now treats erased applications as equal
whatever their evidence, as conversion does.

## Open questions

- Instances declared in parameterized modules and copied by module
  application (`module N = M 3`, `open M 4`, `open Q q`) are described in
  [`0603_instances_under_module_parameters`](0603_instances_under_module_parameters.md).
