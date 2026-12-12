# Expose the strict universes under two-level type theory

Decision 0496 implements the strict sorts in the kernel. Expose them in
source whenever the effective options enable two-level type theory,
including Cubical Agda. Keep the ordinary level and suffix restrictions.
The order used to check fields does not grant an implicit coercion from
`Set` to `SSet`. Cumulativity remains unsupported.

Follow pinned Agda 2.8.0's
[checkSortOfSplitVar and splitCon](https://github.com/agda/agda/blob/3d04bacca842729f9c0869b9287256321b5f450f/src/full/Agda/TypeChecking/Rules/LHS.hs).
A split on a fibrant datatype requires a fibrant motive and admissible
later arguments. The interval can occur as such an argument. Records
and absurd patterns are exempt. A split on a strict datatype can delete
reflexive index equations under `--without-K`. Pass that fact to the
individual unification so it cannot affect a later split on inner equality.

The two-level chapter checks both directions of elimination and both
forms of uniqueness of identity proofs. Thirteen of its fourteen cases
now agree with Agda. The remaining example needs cumulativity.
Agda and agx also check the strict omega hierarchy in `heads_test.ml`.
The renamed sorts, cubical subtypes and homogeneous composition
examples check. The pinned Cubical library checks all eleven definitions
of `Core.Primitives`. Both downstream conformance samples now reach
an implicit argument of `compPathP` in `Foundations.Prelude`.
[Ordinary datatype timing control](../bench/history/2026_12_12_rewrite_proofs_and_imports/README.md#strict-universes)
