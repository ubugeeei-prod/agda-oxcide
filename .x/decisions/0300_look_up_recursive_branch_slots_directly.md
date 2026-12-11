# 0300 Look up recursive branch slots directly

After splitting a constructor during termination checking, the environment
can contain aliases and fields referring to the replaced slot. Refresh all
those references against the same environment. A bare variable's normal
quote and evaluation just turns its absolute level into a list index and
looks it up. Repeating that lookup for every bare variable traverses the
same outer telescope quadratically.

Snapshot the environment into a local array for the duration of the
refresh. Read bare variables by index from the snapshot and keep the
existing evaluator for values with structure. The refreshed environment
contains only values from the snapshot and evaluator, so the array can
leave scope before the next case branch. The size-change comparisons and
their bounds are unchanged.

[Reproducible workload and timings](../bench/history/2026_12_11_recursive_branch_slots/README.md)
