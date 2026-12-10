# Store bounded flags in machine words

`agx-bitset` keeps one mutable set of integer positions in a fixed-capacity
interval. Up to 64 positions use one unboxed word inside the set. Larger sets
use whole native words in unscanned byte storage. Construction rounds the
storage size without overflowing, and index validation precedes every load
or write. The private representation keeps unused lanes unset. The interface
borrows the set, and the pinned compiler checks allocation on its operations
after construction.

Dependent coverage uses the set for slots conditioned by a discarded clause.
Removing a set bit reports its old value, so a slot is consumed once before
attempting its dependency split. Emptiness checks skip 64 absent flags
per word. The existing slot order and work charges apply to each split.

The colocated Agda specification proves fixed-capacity membership, write
isolation, removal's previous-value result, and clear semantics over logical
lanes. Native tests exercise the packed implementation against a boolean array
and include a dependent-coverage telescope crossing two word boundaries.

The [paired measurements](../bench/history/2026_12_10_coverage_bitset/README.md)
record allocation, timing, and whole-process controls. A 133-flag set uses
64 heap bytes per construction in the probe, down from 1,072 for a boolean
array. Longer narrow-coverage batches report 0.52 s of median CPU time with
the set and 0.53 s with the array.
