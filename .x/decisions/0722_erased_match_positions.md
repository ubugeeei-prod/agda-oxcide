# Require a run-time position for an erased constructor match

The upstream rejection suite caught an omission in decision 0720.
An erased constructor at a run-time position cannot be supplied by
run-time code. An erased argument, however, may contain any constructor.
Matching it gives no permission to return erased values at run time.
Require a non-erased slot before the constructor can change the mode.
The same check applies recursively to fields of an erased scrutinee
and to individually erased fields of a live constructor.

The pinned Agda 2.8.0 checker rejects all three erased positions and
accepts the same constructor at a live position. The native tests now
exercise each. The unchanged upstream Issue4638-3 fixture again reports
DefinitionIsErased at 11:7. Issue4638-1 and Issue4638-4 still reject
branching at 10:3 and 13:3.
[Measurements](../bench/history/2026_12_12_rewrite_proofs_and_imports/README.md#erased-match-positions)
