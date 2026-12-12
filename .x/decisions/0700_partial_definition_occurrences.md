# Defer an occurrence under a partially applied cubical definition

An equation between a metavariable and a checked definition using it
can become reflexive when path eta supplies an interval. For instance,
the inverse of function extensionality followed by function
extensionality reduces pointwise to the path itself. When the path
builtin is active, use the evaluator's predicate for definitions
awaiting arguments and the existing flexible occurrence check. A
self-reference prevents assignment and postpones the equation. It
still has to hold once the remaining arguments are known.

Agda 2.8.0 and agx accept the identity on paths written with an
interval clause when a later argument determines the path. Both
reject using a separate fixed path in place of the input.
[Measurements](../bench/history/2026_12_12_rewrite_proofs_and_imports/README.md#occurrences-under-partial-definitions)
