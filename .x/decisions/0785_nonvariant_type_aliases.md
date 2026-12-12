# Preserve nonvariant arguments through closed type aliases

Agda 2.8.0's `test/Fail/Issue7669Unify.agda` defines a family whose
second argument is hidden behind `FUN = Set → Set`. The family ignores
that argument. At `dd052f76`, agx stopped inspecting its type at `FUN`,
compared every argument and incorrectly inferred the hole in `f _`.

Follow `Agda.TypeChecking.Polarity.dependentPolarity` by exposing the
next function binder before computing dependencies. For a visible,
closed alias with a single clause and no patterns, inspect the body
with solved metas instantiated. Charge one step and one depth level per
unfolding. Keep the existing conservative fallback for sealed definitions,
applied aliases and functions requiring pattern matching. General weak
head reduction that preserves syntax under binders remains open.

Full normalization lost a dependency in a differential test. With
`Drop _ = Set`, an alias for `(X : Set) → Drop X` still mentions X in
its result. Normalizing away that occurrence let two distinct arguments
compare equal, contrary to Agda's `UnequalTerms`. The elaboration test
keeps this negative control alongside the unresolved hole, a successful
comparison with different unused arguments and inference from a used
argument. Core tests cover chained aliases, sealing and step exhaustion.

Pinned Agda and all four agx evaluators rejected `Issue7669Unify.agda`
at 20:7 and accepted `test/Succeed/Issue7669.agda`. The
[paired measurement](../bench/README.md#argument-polarity-through-aliases)
uses an input both revisions accept.
