# Instances under module parameters

Instance declarations in a parameterized module, including an anonymous
`module _ {A : Set} where`, were refused as unsupported, and so was applying
a record module whose field is declared `field instance`. Copies made by
`module N = M 3` and `open M 4` were never candidates. This record covers
the third instance round.

## Decision

An instance declared under module parameters is indexed by the class its
type ends in under those parameters, as Agda's `addTypedInstance` reads
the type with the parameters in the context. Search applies a global
candidate to as many variables of the context as its scope entry takes:
within the declaring module these are the module's parameters, as
`freeVarsToApply` gives them, and outside it the candidate's type still
binds them. An explicit parameter therefore makes the candidate unusable
outside its module (`InstanceNoCandidate`, as pinned Agda reports), and a
hidden one becomes a metavariable that the comparison may solve or leave
unsolved. An anonymous instance is still a candidate only in its own module
and takes the parameters recorded when it was registered.

Module application follows `applySection`, which makes the copy of an
instance an instance (`addNamedInstance` in `copyDef`). The copy of a
projection of a `field instance` is one too, so `where open Q q` and
`open Q {{...}}` bring the field into search. The copy is indexed under the
application's context; a copy that still takes an explicit argument, as
from applying a two-parameter module to one argument, is not registered,
and no warning is reported for it. Two applications of the same module
give two candidates and the goal is ambiguous, as in pinned Agda.

A named `where` module of a clause is a module parameterized by the
clause's variables, so its instances are registered the same way. Its
entries are in scope only within the clause, and so are its instances:
pinned Agda reports `InstanceNoCandidate` for a use after the clause. An
anonymous instance there stays unsupported.

## Awake equations

A candidate's comparison retried every postponed equation and discarded
the candidate if any of them failed. Agda's `checkCandidateForMeta` wakes
only the constraints blocked on metavariables the comparison solved. In
`Data.Rational.Unnormalised.Properties`, an unrelated postponed equation
about `_/_` applications failed when retried inside the trial, while
outside it the equation succeeds once the goal of `*≡*` is known, so the
omitted `.{{_ : NonZero (p ℕ.* r)}}` pattern variable was discarded and the
module stopped with `No instance of type NonZero (p * r)`. A search now
records which metavariables each postponed equation waits on, and a
candidate wakes only those whose metavariables its comparison solved.
`Data.Rational.Unnormalised` and its `Properties` check.

## Goals that Agda does not search yet

Differential probes and seeded fuzzing against pinned Agda found three
places where agx searched where Agda does not:

- The domain of a non-dependent instance arrow, `{{C A}} → B`, was a
  candidate in `B`. Agda checks a non-dependent function type without its
  domain in the context, so `q : {A : Set} → {{C A}} → (x : A) → m x` is
  `InstanceNoCandidate`, while `{{_ : C A}} →` binds a candidate. The slot
  stays inaccessible to metavariables, as before, and is now skipped by
  search, together with its instance fields. A clause still binds the
  argument as an instance variable. agx accepted the first form.
- A goal that mentions a generalizable variable of the signature being
  checked was searched at once, so the sole candidate `eqNat` solved
  `x.A := Nat` in `postulate q : (x ≈ x) ≡ true` for `variable x : A`,
  which Agda rejects with `No instance of type Eq x.A`. Such a goal now
  waits until generalization binds the variables, and is then searched
  with them as bound variables (`bound_generalized`). The same change
  makes `q : (y ≈ y) ≡ (y ≈ y)` for `y : Carrier S` find the instance field
  of the bound `S`, which agx rejected and Agda accepts.
- With `--backtracking-instance-search`, a goal whose class is applied to
  an unsolved metavariable, also inside a definition or constructor
  application, waits, as Agda's `areThereNonRigidMetaArguments` makes it.
  Level arguments and frozen metavariables, which stand for bound
  generalizable variables, do not count. Searching `C (?A z)` against
  `cList : {{C A}} → C (List A)` had exhausted the depth. Agda also exempts
  metavariables that a postponed equation constrains rigidly; agx does not
  track those yet, so it may wait where Agda searches.

The fixtures `rejected/instances/unnamed_arrow_domain.agda` and
`rejected/instances/generalizable_goal.agda` record the two rejections.

## Solutions compared as applied

Agda's `dropSameCandidates` drops a later candidate whose solution equals
the first one's, unless either solution still holds a metavariable the
comparison made. agx looked for such a metavariable after evaluating the
solution, which unfolds the candidate: `i1 {_X} {{_}}` for
`i1 : {X : Set} {{_ : C X}} → C Nat` became a record without `_X`, equal to
that of `i0 : C Bool` when both bodies are `record { c = λ _ → 1 }`, and
`it : C Nat` was accepted through `i1 {Bool}`. Pinned Agda leaves the goal
`C _X` unsolved. The candidate as applied now decides: a metavariable the
comparison made that is unsolved, or solved to a term that holds another,
means there is no solution to compare. Instance fuzzing found the case
(third family, seed 20); `rejected/instances/unfolded_same_solution.agda`
records it.

## Ambiguous instance names

A name that two openings bring is ambiguous in scope, and Agda keeps each
meaning a candidate. agx matched only a scope entry that named one
definition, so with `open Q qv` at the top and `where open Q qq` in a
clause, the top-level copy of `field instance q` was no candidate and the
goal was solved by another instance; pinned Agda lists `i1`, `q`, and `q`
and leaves the goal unsolved. Each meaning of an ambiguous entry now makes
its definition visible (third fuzzing family, seed 563).

## Upstream rejections

Running agx on the instance cases of Agda's `test/Fail` found two more
wrong acceptances, now in `upstream_rejected.tsv`:

- `Issue551a`: an irrelevant definition, `instance .a : A`, was a
  candidate for a relevant goal. It now serves only an irrelevant goal,
  as an irrelevant local instance already did; pinned Agda reports
  `InstanceNoCandidate` for the relevant one and accepts the irrelevant.
- `Issue7486` and `Issue7486b`: an instance whose type ends in a function
  application stuck on a variable, `i : {d : D} → F d`, was filed under
  `F` and so was no candidate for `A`. Agda 2.8.0 files instances in a
  discrimination tree where such a type is a wildcard, a candidate for
  every class, and reports the goal `A` unsolved with candidates `a` and
  `i`. agx now files it under a wildcard key and adds those candidates to
  every class's, in the order of declaration.

## Upstream acceptances

The instance cases of Agda's `test/Succeed` showed two gaps. `…`, which
Agda reserves as the spelling of `...`, was read as a name, so
`open R ⦃ … ⦄` was an application to a hidden argument and refused; it is
now the ellipsis, which brings `Issue1466`, `Issue2008a` to `c`,
`Issue2296` to `c`, `Issue2760`, and `Issue3434`. A mutual block declared
the signatures of its private and abstract blocks first but not those of an
instance block, so in `Issue2753` the body of `r` could not use `r′`
declared after it; the signatures of a top-level instance block are now
declared, and their instances registered, with the others. Pinned Agda
names both `eqList` and `go` for the failed termination check of a mutual
instance whose record expression calls `go`; agx, which reports one,
now names `eqList`.
An overlap pragma inside an instance block, after the instance it marks,
was refused; it is now taken as one after the block, which brings
`Overlap1` and `Issue7250`.
An anonymous instance with a signature, `_ : D Bool` and `_ = mkD true`
in an instance block, was refused; it is now registered by its signature
and never put in scope, so several can share a block, as in `Issue2498`.

## Evidence

- Feature cases `ch38/ex21_parameterized_instances` (accept) and
  `ch38/ex22_copied_instances_ambiguous` (reject with
  `UnsolvedConstraints`) agree with `./x oracle`.
- Pinned Agda 2.8.0 agreed with agx on probes for instances applied to
  their module's parameters, explicit and hidden parameters outside the
  module, `module N = M 3`, `open M 4`, both together, renaming and
  `using ()`, a postulated instance in a parameterized module, an imported
  parameterized module, `open Q {{...}}` and `module R = Q q` for a
  `field instance`, a private instance in a parameterized module, and an
  `OVERLAPPABLE` instance copied by `open M 4`.
