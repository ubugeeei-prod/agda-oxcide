# Compare constructor fields at their known types

Ordinary conversion runs first. If conversion of two checked types with
the same datatype head fails, use the datatype telescope to establish a
common type for each pair of arguments. When the arguments have the same
saturated constructor, instantiate its field telescope from the datatype
parameters and earlier fields. Check the resulting constructor type
against the expected carrier.

Two scoped variables at the same function type can be equal because the
codomain is an eta record whose fields are all irrelevant. Instantiate
each Pi codomain with a fresh rigid variable. Fields that can be observed
and records without eta retain their ordinary conversion rules. The
fallback does not assign metavariables and charges argument traversal and
recursive comparisons to the typing budget.

In the standard library `¬ A` is a function returning
`Irrelevant Empty`. The result of `ofⁿ` retains the refutation in a
relevant field, so comparison needs the type of that field. The pinned
`Relation/Nullary/Decidable.agda` checks all 81 definitions. The Agda
Categories core advances to implicit inference at
`Relation/Binary/PropositionalEquality.agda:80:65`. The focused replay
preserves all 36 sampled acceptances and advances all 24 sampled
dependents past the Decidable blocker.

The native tests cover saturation, constructor identity, different Pi
domains, relevant fields and disabled eta. The safe Agda example checks
equality through a genuinely dependent function field.

[Paired native measurements](../bench/history/2026_12_10_typed_refutation/README.md)
