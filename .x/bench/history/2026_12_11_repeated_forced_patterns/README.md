# Repeated pattern variables forced by indices

Compare release builds of `a9ddc6c` and that revision plus
[decision 0244](../../../decisions/0244_repeated_forced_pattern_variables.md).
Both use OxCaml 5.4.0-ox9 and Dune 3.22.2 on an Apple M2 Max with macOS 26.6.2.

The pinned corpus accepts 573 of 2,919 files with zero incomplete checks.
Five more standard library modules now pass, including
`Relation.Binary.Construct.Add.Infimum.NonStrict` and
`Tactic.RingSolver.Core.NatSet`. Every prior acceptance is retained.
The standard library reaches 532 accepted files of 1,187.

Fresh-process Hyperfine 2.0.0 controls use three warmups and 15 samples per
lane in each order. Instruction count medians differ by at most 0.07%.
Median peak RSS falls by 0.03–0.07 MiB.

| Module | Forward median ms, baseline / candidate | Reverse median ms, baseline / candidate |
| --- | ---: | ---: |
| `Data.Nat.Base` | 26.76 / 26.93 | 26.72 / 27.35 |
| `Function.Bundles` | 58.92 / 58.77 | 60.53 / 59.00 |
| `Algebra.Bundles` | 76.82 / 76.88 | 75.73 / 77.99 |

[All 180 samples](samples.csv)
