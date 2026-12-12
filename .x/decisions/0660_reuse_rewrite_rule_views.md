# Reuse the active rewrite table across imports without rules

The current module’s interface holds its immutable rule-number list,
newest first. Import replay prepends new registrations and preserves the
same list when it finds none. Use that identity to leave the active table
in place on quiet events. Build the per-head lists by walking rules oldest
first, preserving priority while removing the intermediate reversal.
Dependency checks already save and restore the active table around each
imported module.

The executable case checks a shared transitive import and a new
registration. The safe interface model proves that nested events without
registrations preserve the rule-number list.

The [paired check workload](../bench/history/2026_12_12_rewrite_view_reuse/README.md)
keeps the same output and checks a proof that uses a rewrite rule after
400 unrelated imports. Wall median fell from 37.19 ms to 29.86 ms.
