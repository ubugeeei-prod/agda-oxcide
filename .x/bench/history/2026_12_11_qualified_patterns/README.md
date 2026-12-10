# Qualified constructor patterns

Compare release builds of `d5d06e9` and that revision plus
[decision 0241](../../../decisions/0241_qualified_constructor_patterns.md).
Both use OxCaml 5.4.0-ox9 and Dune 3.22.2 on an Apple M2 Max with macOS 26.6.2.

The pinned corpus accepts 557 of 2,919 files with zero incomplete checks.
Nine new standard library modules pass, including `Data.List.NonEmpty.Base`,
`Data.List.NonEmpty`, and `Data.List`. Every prior acceptance is retained.
The standard library reaches 517 accepted modules of 1,187.

Fresh-process Hyperfine 2.0.0 controls use three warmups and 15 samples
per lane in each order. Instruction count medians differ by at most
0.08% and median peak RSS differs by at most 0.24 MiB.

| Module | Forward median ms, baseline / candidate | Reverse median ms, baseline / candidate |
| --- | ---: | ---: |
| `Data.Nat.Base` | 27.22 / 26.63 | 26.52 / 26.62 |
| `Function.Bundles` | 59.81 / 59.71 | 60.05 / 58.92 |
| `Algebra.Bundles` | 76.07 / 77.30 | 77.29 / 79.30 |

[All 180 samples](samples.csv)
