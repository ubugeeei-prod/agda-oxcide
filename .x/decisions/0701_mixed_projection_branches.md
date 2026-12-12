# Check mixed projection clauses in the branch context

A result family can return a record for some inputs and an unrelated
type for others. Planning all projections before splitting then loses
the type of the projected branch. For definitions mixing ordinary
and projected clauses, group adjacent projections with token-identical
argument patterns. Check a copattern lambda as that branch's body.
This reuses the field planner, coverage and the surrounding clause's
boundary checks after the split.

Require a single unshadowed field identity and preserve each argument
after the projection. Nested projections, non-atomic operator patterns
and auxiliary blocks in mixed groups remain unsupported. Uniformly
projected definitions keep the existing planner.

Agda 2.8.0 and agx compute the predecessor in a pair built by mixed
clauses. Both compute a projected successor function in the true
branch of a Boolean family, whose false branch returns a natural.
Both reject omitting the function field.
[Measurements](../bench/history/2026_12_12_rewrite_proofs_and_imports/README.md#mixed-projection-branches)
