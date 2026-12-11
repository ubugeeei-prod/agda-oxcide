# Invert blocked calls as Agda's useInjectivity does

Record [0525](0525_injectivity_inversion.md) proves when inverting a call
through its single candidate clause loses no solution. This record lands
the inversion in `core/unify.ml` and the instance-search step it exposed.

## What changed

`Unify.clause_inverse` computes upstream's `checkInjectivity` from a case
tree. `Unify.use_injectivity` and `Unify.invert_clause` follow
`useInjectivity` and `invertFunction` in `Agda.TypeChecking.Injectivity`
at tag v2.8.0. They replace `constructor_headed` and
`returns_distinct_head`, including the argument heads of
[0531](0531_argument_heads_in_injectivity.md), which the same rules
cover.

- A clause's head is the head of its body: a constructor, a datatype or
  postulate, a function type, a sort, or a literal in constructor form.
  A single-clause function without a match is unfolded first, as
  `reduceHead` unfolds aliases. Any other body has an unknown head.
- A body that is a variable bound directly by an argument pattern is a
  head at that argument position (`topLevelArg`). A variable bound inside
  a constructor pattern makes the function not injective.
- The function needs one clause with a proper match, and at most one
  clause with an unknown head. A split on a computed value, as
  with-abstraction makes, and a copattern clause have unknown heads.
- For `f us = v` with `f us` waiting for a metavariable, an argument head
  takes the head of the argument at that position (`instantiateVarHeads`).
  A clause applied to more arguments than it has patterns keeps its head
  only if nothing can eliminate it (`checkOverapplication`).
- If `v` is a call of `f` stuck for good and no clause can return `f` or
  an unknown head, the arguments are compared. Otherwise the clauses with
  the head of `v` and the unknown clause are the candidates. None is a
  type error, several postpone, and one is inverted: its patterns are
  compared with the arguments and the call is unfolded once. If it does
  not unfold, the assignments are undone and the equation waits. A
  mismatch after that fails the equation, as upstream reports
  `UnequalTerms`.
- A variable that an index refinement of the case tree fixes is a dot
  pattern, as upstream's `DotP`. Dot patterns are compared after the
  other patterns.

Upstream makes each pattern variable a metavariable over the whole
context and prunes it when a blocking metavariable's solution cannot
see it. agx does not prune metavariables inside a solution, so a pattern
variable compared first with a metavariable argument gets that
metavariable's scope. A variable first used by a dot pattern gets the
whole context.

## Instance candidates retry postponed equations

With inversion, `Data.Nat.DivMod` stopped at 303:31:

```agda
o % pm % m ≡⟨ %-congˡ (m%n≡m∸m/n*n o pm) ⟩
```

`%-congˡ : .{{_ : NonZero o}} → m ≡ n → m % o ≡ n % o`. `_%_` has one
clause, `m % suc n = mod-helper 0 n m n`, whose head is unknown, so
`?m % ?o = (o % pm) % m` waits, as it does in Agda. The irrelevant
instance `NonZero ?o` has three candidates: the instances for `m` and for
`pm`, and `suc-nonzero`. Pinned Agda 2.8.0 with `-v tc.instance:15`
shows that `checkCandidateForMeta` runs `solveAwakeConstraints` after
comparing a candidate's type. With `?o := pm`, the woken equation
`(o % pm) % pm = (o % pm) % m` fails, so that candidate is dropped, and
the first remaining one is taken because the instance is irrelevant.
agx compared only the types and took the `pm` instance. Before this
change, `returns_distinct_head` had compared the arguments of `_%_` and
solved `?o := m` first, which Agda does not do.

`Core.wake` retries the postponed equations inside a trial, and
`Instances.check` calls it after comparing a candidate's type. A
candidate that makes a postponed equation false no longer fits.

## Evidence

Pinned Agda 2.8.0 gives the same answer as agx on each program below.

- Record 0525's programs: `f _ ≡ a` is solved; `f _ ≡ b`, `two _ ≡ a`,
  and `h _ ≡ a` stay unsolved; `f _ ≡ c` and the unfolded single-clause
  `g _ ≡ b` report `UnequalTerms`. `metas_test.ml` checks them, and the
  owned fixtures `solvable_metas.agda`, `rejected/metas/inversion_*.agda`,
  and `rejected/mismatch/inversion_*.agda` repeat them for `./x oracle`.
- `?n + m = n` and `different-tail` report `UnequalTerms` in Agda. agx
  used to leave them unsolved; the tests now expect the mismatch.
- `Shape k (Pick f) = Front Impossible` reports `Pick _f != Impossible`
  in Agda, and agx now reports the mismatch too.
- The `_%_` program in `solvable_metas.agda` is accepted by both and
  rejected by agx without the instance retry.

On the testbox at base `81103c8b`, with inversion, the instance retry,
and the partial-application change of
[0551](0551_partial_applications_by_eta.md), the standard library goes
from 932 to 944 accepted modules and loses none. It gains
`Data.Fin.Subset.Induction` and `.Properties`, the `Infix` and `Suffix`
`Properties` modules, `Data.List.Relation.Unary.Sorted.TotalOrder.Properties`,
`Data.List.Sort`, `Data.List.Sort.MergeSort` and its `Properties`, and
`Data.Nat.Logarithm` with its `Core`. agda-categories stays at 336 of 502
with the same modules.

## Not covered

- Upstream bounds the inversion depth (`maxInversionDepth`) and warns
  when it is reached. agx relies on the step budget.
- An equation whose result is a record with eta is left open: upstream
  compares it by its fields, and a projected call is over-applied.
