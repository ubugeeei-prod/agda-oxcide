# Fall back when erased evidence cannot be reused

`Data.Rational.Unnormalised.Properties` stopped at 1249:30 with
`No instance of type NonZero (p * r)`. Decision
[0614](0614_instances_under_module_parameters.md) unblocked it by waking
only the equations that an instance candidate's comparison unblocked, as
upstream's `checkCandidateForMeta` does. The equation that failed on retry
was still wrongly reported unequal, and a spurious `Different` can reject a
program anywhere a postponed equation is retried.

## The comparison

The failing equation compared two applications of `_/_` in the
`*-cancelˡ-/` chain, whose irrelevant `NonZero` evidence was
`erased (erased _m)` on one side and `erased _m′` on the other. The two
calls are stuck on the variable `r`, so their arguments are compared one
by one, and the evidence arguments go to `reuse_erased_evidence`. That
strips the `erased` wrappers and tries to solve an irrelevant goal with
the other witness. An earlier argument had already solved `_m` from
`_m′`, so the attempt was `_m′ := _m′`, whose occurs check raises
`Mismatch`. The exception escaped the reuse, although its comment said a
failed assignment adds no equation.

Upstream's `compareIrrelevant` tries `assign` in each direction and
catches any error with a fallback that succeeds.

## Decision

`reuse_erased_evidence` now catches `Mismatch` from the assignment,
restores the recursion depth, and tries the other direction, as it already
did when the assignment returned `false`. Irrelevant arguments never make
two applications unequal.

## Evidence

- A `unify` test compares `erased (erased ?m x)` with `erased (?m x)` and
  `erased (?m x)` with `erased (suc (?m x))` for an irrelevant goal `?m`.
  Both fit and leave `?m` open. Before the change both were `Different`.
- With the narrowed wake of 0614 reverted, this change alone lets
  `Data.Rational.Unnormalised.Properties` check (641 definitions). An
  `AGX_DBG` trace showed the `_/_` equation was the only retried equation
  in the module that failed spuriously. The two other failures in candidate
  trials compare `∣ i ∣` of a variable with `suc _`. Upstream rejects those
  too.

## Corpus

On the testbox, against base `4565142d`, which lacks the narrowed wake,
this change and 0622 add `Data.Rational.Unnormalised`, its `Properties`
and `Solver`, and `Data.Integer.DivMod` to the accepted standard library
modules. No module of the five fixtures was lost.
