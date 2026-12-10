# Use a dense inverse for wide rigid patterns

A reversed context repeatedly scans the sparse inverse during both
construction and renaming. For raw rigid arguments in a bounded, dense
context, initialize one local array and resolve each level by index.

Use the table for 32 to 4,096 arguments, with at most four context slots per
argument and 4,096 slots in total. Validation precedes allocation. Duplicate
levels and missing levels have distinct cells. A fresh binder has an implied
position and needs no new cell. Keep the sparse inverse for projections,
forced arguments, and sparse or out-of-range contexts.

The colocated Agda model proves agreement between dense and sparse lookup.
Native cases cover their boundaries and enforce the heap allocation budget.
The [paired samples](../bench/history/2026_12_10_dense_inverse/README.md) retain
the 512-variable reversed solve and the slower 32-variable identity control.
