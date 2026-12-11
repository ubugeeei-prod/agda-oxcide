# Lower unary and binary Boolean case trees

Support saturated calls to earlier checked Boolean clauses with one or two
explicit, relevant parameters. A fixed unboxed product carries the operands
evaluated in caller order. Inside a clause, `Bind` makes the next operand
available. Case-tree split slots count from the first binding, while term
indices count backward from the newest binding. The two nullary Boolean
constructors preserve the binding order in both branches.

Each split checks its datatype, slot, branch count, field counts, and absence
of index refinements. Both exits pass an I64 zero or one to a typed forward
merge. Application nodes pay for the first split of each call. Additional
splits and all emitted expressions share 256 visits, including branches
that execution will never select. Keep the 8,192-word cap and zero-argument
entry ABI. Direct clause bodies and exhaustive Boolean splits are supported.
Other checked forms, including lambda bodies and constructor fields, retain
their unsupported diagnostics at the lowering boundary.

The colocated safe Agda model proves representation preservation for either
operand, nested splits, and saturated binary composition. Executable tests
compare all four implication inputs with Agda witnesses, check reversal of
the two body indices, link host objects independently for both result values,
and distinguish visits 256 and 257. The existing nested unary CLIF snapshots
still match byte for byte.

## Performance

Release builds on Apple Silicon used the pinned OxCaml against `537a89d` in
the same process. Each cell is the median of nine 100,000-operation batches.
Before and after ran in alternating order on the same prechecked source.
The harness verified identical CLIF bytes and JIT results for each prior
entry before timing lowering alone. Allocation counts cover the OCaml heap.

| Entry | Previous CPU ns | Current CPU ns | Previous bytes | Current bytes |
| --- | ---: | ---: | ---: | ---: |
| `literal-true` | 80.9 | 80.5 | 488 | 488 |
| `two-flips` | 539.5 | 550.2 | 2360 | 2312 |
| `nested-true` | 773.7 | 787.0 | 3304 | 3224 |
| `composed-binary` | — | 619.6 | — | 2312 |

Accepted unary inputs used less heap and took about 2% more CPU time in
this replay, with increases of 4% to 5% in the first run. Trials with boxed
operands and specialized shallow branches left the throughput cost and
added allocation or code duplication. Keep a single traversal for now.

Final CPU samples in nanoseconds per lowering, in sample order:

```text
literal-true before    94.0  81.8  80.0  80.1  80.3  80.9  82.1  83.5  80.9
literal-true after     80.1  79.2  78.4  81.3  79.6  80.5  81.4  82.0  81.4
two-flips before      542.2 538.7 539.5 545.9 547.0 532.0 527.2 526.7 541.9
two-flips after       547.7 542.5 547.9 550.2 552.5 569.3 546.6 569.7 558.4
nested-true before    790.1 773.7 758.8 746.7 771.2 748.0 779.5 793.1 784.3
nested-true after     781.0 778.6 786.2 774.4 787.0 796.1 815.6 802.2 837.4
composed-binary after 620.8 625.0 619.6 622.1 605.1 612.9 609.0 605.4 638.9
```
