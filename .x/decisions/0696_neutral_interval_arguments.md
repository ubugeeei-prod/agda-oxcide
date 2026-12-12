# Prune an interval application according to its path

Agda represents interval application as an elimination on the path.
agx stores a primitive with the level, family and endpoints as well.
When pruning a family argument, inspect a variable or blocked path
applied to the point. The ordinary neutral rules in 0488 then see the
head and its actual arguments. Do not count the stored type or the
endpoints as additional rigid occurrences. A constructor applied at
an interior point can now be matched on, so it must stay out of
neutral pruning.

Agda 2.8.0 and agx infer the motive of empty elimination on both a
path variable and an absurd definition stuck on a variable. Both leave
the motive unsolved on a squash constructor. The pinned Nullary
properties now check all 66 definitions. The next shared failure is
the overloaded successor passed to congruence in FinData.
[Measurements](../bench/history/2026_12_12_rewrite_proofs_and_imports/README.md#neutral-interval-arguments)
