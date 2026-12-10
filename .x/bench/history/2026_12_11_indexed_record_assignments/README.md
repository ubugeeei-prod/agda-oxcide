# Indexing wide record assignments

Compare release builds of `5d6ee14` and that revision plus
[decision 0236](../../../decisions/0236_index_wide_record_assignments.md).
Both use OxCaml 5.4.0-ox9 and Dune 3.22.2 on an Apple M2 Max with macOS 26.6.2.

The workload defines a record of natural numbers, assigns values in reverse
declaration order, and proves that its first and last projections return
their assigned values. Both builds accept the same inputs and emit identical
HIR at widths 32 and 128. The 2,048-field input exceeds the separate
HIR dump depth limit and checks successfully in both builds.

Each lane runs the native `agx check --include <fixture-dir> <fixture>`
with Hyperfine 2.0.0, two warmups and seven fresh-process samples in each
order. At 2,048 fields, instruction count falls from 1.036 billion to
478 million and peak RSS falls from 19.05–19.08 MiB to 18.42 MiB.
The times at the indexing threshold increase by 0.07–0.10 ms.

| Fields | Forward median ms, baseline / indexed | Reverse median ms, baseline / indexed |
| ---: | ---: | ---: |
| 8 | 4.98 / 5.05 | 5.07 / 4.96 |
| 24 | 5.02 / 4.89 | 4.98 / 4.94 |
| 32 | 4.89 / 4.95 | 4.80 / 4.91 |
| 128 | 5.50 / 5.36 | 5.47 / 5.30 |
| 512 | 11.19 / 8.80 | 11.15 / 8.78 |
| 1,024 | 27.70 / 17.02 | 27.65 / 17.16 |
| 2,048 | 103.20 / 62.77 | 102.36 / 63.48 |

The pinned corpus retains identical outcomes across 2,919 files, with
530 accepted and zero incomplete checks. Standard library controls use
three warmups and 15 fresh samples per lane in each order. Median
instructions differ by at most 0.06% and peak RSS rises by at most
0.10 MiB.

| Module | Forward median ms, baseline / indexed | Reverse median ms, baseline / indexed |
| --- | ---: | ---: |
| `Data.Nat.Base` | 28.58 / 27.34 | 27.30 / 26.47 |
| `Function.Bundles` | 59.49 / 59.01 | 59.57 / 59.37 |
| `Algebra.Bundles` | 75.91 / 76.21 | 75.62 / 76.77 |

[Wide record samples](wide_samples.csv) and [standard library samples](stdlib_samples.csv).
