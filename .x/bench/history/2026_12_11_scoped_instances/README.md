# Clause-local instance definitions

Compare release builds of `36e2dc0` and that revision plus
[decision 0245](../../../decisions/0245_clause_local_instances.md).
Both use OxCaml 5.4.0-ox9 and Dune 3.22.2 on an Apple M2 Max with macOS 26.6.2.

The pinned corpus accepts 574 of 2,919 files with zero incomplete checks.
`Data.Nat.Combinatorics.Base` is the additional acceptance and the
standard library reaches 533 of 1,187. Every prior acceptance remains.
`Data.Nat.DivMod` passes the inline `where instance` syntax check and
reaches the implicit argument in its dependency `Function.Properties.RightInverse`.

Fresh-process Hyperfine 2.0.0 controls use three warmups and 15 samples
per lane in each order. Instruction count medians differ by at most
0.04% and median peak RSS increases by at most 0.07 MiB.

| Module | Forward median ms, baseline / candidate | Reverse median ms, baseline / candidate |
| --- | ---: | ---: |
| `Data.Nat.Base` | 27.49 / 27.10 | 27.49 / 26.93 |
| `Function.Bundles` | 60.07 / 62.65 | 60.53 / 60.58 |
| `Algebra.Bundles` | 76.82 / 76.69 | 77.60 / 76.05 |

[All 180 samples](samples.csv)
