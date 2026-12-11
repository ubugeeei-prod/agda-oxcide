# Defer weak erasure occurrences in inferred solutions

Agda 2.8.0 preserves strong rigidity under data and record type
constructors and constructor fields. It weakens occurrences in
ordinary function arguments and in eliminations of a rigid
variable. A reference to an erased name at a strong position
produces `MetaErasedSolution`. At a weak position, the equation
remains unsolved.

Track the position during the existing typed solution check.
Keep obligations with a weak erased occurrence until the group
can no longer settle them, since installing a definition may
change the candidate's normal form. Keep the separate waiting
state for occurrences whose relevance or reduction depends on
unresolved terms. A typed metavariable created in an irrelevant
position reports an unsolved metavariable if its only solution
uses an erased definition.

The owned argument and postfix projection fixtures both produce
`UnsolvedConstraints` and `UnsolvedMetaVariables` in pinned Agda.
The agx rejection snapshots capture the constraint diagnostic at
the corresponding goal. The elaboration tests also cover a
strong occurrence beneath a datatype and a forward reference
whose definition exposes a weak occurrence.

Agda postpones equations during core inversion. agx classifies
the candidate during typed obligation settlement, after core
unification has assigned the candidate.

[Metavariable and standard-library measurements](../bench/history/2026_12_12_weak_solution_erasure/README.md)
