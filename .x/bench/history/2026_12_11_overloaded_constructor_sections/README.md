# Inference for overloaded constructor sections

Compare release builds of `219125d` and that revision plus
[decision 0228](../../../decisions/0228_overloaded_constructor_sections.md).
Both use OxCaml 5.4.0-ox9 and Dune 3.22.2 on an Apple M2 Max with macOS 26.6.2.

The corpus now accepts 505 of 2,919 files and 467 of 1,187 standard library
files. It keeps all previous acceptances and completes every check. The 28
newly accepted modules include `Data.Nat.Properties`,
`Data.Vec.Relation.Unary.All`, and `Algebra.Operations.Semiring`. Agda 2.8.0
also checks the pinned source of `Data.Nat.Properties` independently.

Fresh-process Hyperfine 2.0.0 samples use a warm filesystem cache, three
warmups and 15 samples per lane in each order. Median instruction counts
differ by at most 0.04% and median peak RSS differences stay below 0.07 MiB.

| Module | Forward median ms | Reverse median ms |
| --- | ---: | ---: |
| `Data.Nat.Base` | 27.24 / 26.55 | 26.38 / 27.00 |
| `Function.Bundles` | 58.80 / 59.43 | 58.75 / 59.49 |
| `Algebra.Bundles` | 75.78 / 75.57 | 75.95 / 76.89 |

[All 180 samples](samples.csv)
