# Overloaded pattern synonyms

Compare release builds of `cd5aac0` and that revision plus
[decision 0243](../../../decisions/0243_overload_pattern_synonyms.md).
Both use OxCaml 5.4.0-ox9 and Dune 3.22.2 on an Apple M2 Max with macOS 26.6.2.

The pinned corpus accepts 568 of 2,919 files, with zero incomplete checks.
The new acceptance is `Relation.Binary.Construct.Add.Extrema.Equality`,
with 29 definitions checked. It overloads the nested `[_]` synonym from
the Nullary module with its own nested constructor pattern. Every prior
acceptance remains.

Fresh-process Hyperfine 2.0.0 controls use three warmups and 15 samples
per lane in each order. Instruction count medians differ by at most
0.04% and median peak RSS differs by at most 0.04 MiB.

| Module | Forward median ms, baseline / candidate | Reverse median ms, baseline / candidate |
| --- | ---: | ---: |
| `Data.Nat.Base` | 26.66 / 26.68 | 26.62 / 26.55 |
| `Function.Bundles` | 59.96 / 58.91 | 59.19 / 60.03 |
| `Algebra.Bundles` | 75.76 / 75.72 | 77.77 / 75.66 |

[All 180 samples](samples.csv)
