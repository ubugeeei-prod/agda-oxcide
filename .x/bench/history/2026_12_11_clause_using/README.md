# Left-hand side using bindings

Compare release builds of `76e6b4b` and that revision plus
[decision 0240](../../../decisions/0240_left_hand_side_using_bindings.md).
Both use OxCaml 5.4.0-ox9 and Dune 3.22.2 on an Apple M2 Max with macOS 26.6.2.

The corpus retains identical outcomes for all 2,919 files, with 548 accepted
and zero incomplete. Standard library root `Data.Tree.AVL.Indexed` moves
past the syntax error at its first `using` and reaches the overloaded
`just` in its dependency `Data.Maybe.Properties` at line 84.

Fresh-process Hyperfine 2.0.0 controls use three warmups and 15 samples per
lane in each order. Instruction count medians differ by at most 0.04% and
median peak RSS by at most 0.05 MiB.

| Module | Forward median ms, baseline / candidate | Reverse median ms, baseline / candidate |
| --- | ---: | ---: |
| `Data.Nat.Base` | 26.65 / 26.96 | 27.40 / 27.03 |
| `Function.Bundles` | 59.57 / 59.49 | 60.05 / 59.97 |
| `Algebra.Bundles` | 75.60 / 75.81 | 75.87 / 76.95 |

The same candidate binary also checks equivalent generated sources in both
orders, each with 300 functions returning the sum of a pair's fields and
300 reduction witnesses. Agda 2.8.0 also accepts both. The `using` input
reports 604 checked definitions and the inline `with` input reports
904, including 300 auxiliary functions.

With two warmups and seven fresh processes in each order, median elapsed
time is 11.83 / 11.59 ms for `using` and 12.83 / 12.80 ms for inline
`with`. Median instructions are 89.0 / 89.0 million and 100.1 / 100.1
million. Peak RSS is about 15.9 MiB and 15.8 MiB respectively.

[Standard library samples](stdlib_samples.csv) and [generated workload samples](workload_samples.csv).
