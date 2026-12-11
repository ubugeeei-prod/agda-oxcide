# 0329 Resolve reciprocal universe bounds

The equations `a = a ⊔ b` and `b = a ⊔ b` together entail `a = b`.
On its own, the first equation leaves all levels below `a` available for
`b`. Keep that equation postponed when the opposite bound is unavailable.

Recognize the pair only for distinct bare level metavariables with zero
offsets and a two-component maximum. The metavariables take no context
arguments, so their occurrences can be compared across binder depths.
Look at most 32 postponed equations back, charging the solver's step
budget for each inspection. Use ordinary metavariable equality when the
opposite bound is found. The earlier equation remains available for retry.
Shifted levels and compound applications retain their existing checks.

In the standard library, applying the list applicative requires the domain
and codomain of the supplied functions to share a universe. The separate
inferred levels create both bounds when the list arguments and the result
are checked. Previously the first bound failed an occurs check. The pinned
`Data.List.Relation.Unary.Any.Properties` now checks all 246 definitions.

The safe Agda examples prove equality from the two bounds and exercise
the shared universe in a generalized signature. Native cases preserve a
strict one-sided solution, reject a successor cycle, and roll back a trial
that uses the opposite bound. Agda 2.8.0 also rejects a one-sided source
whose implicit level remains ambiguous.

The [compatibility replay and performance samples](../bench/history/2026_12_11_reciprocal_universe_bounds/README.md)
record the affected roots, first diagnostics, and costs on accepted controls.

[Agda 2.8.0 level equality and bound simplification](https://github.com/agda/agda/blob/v2.8.0/src/full/Agda/TypeChecking/Conversion.hs#L1549-L1574)
