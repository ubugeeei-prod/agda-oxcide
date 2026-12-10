# Patterns in typed binder groups

Compare release builds of `4d99f69` and that revision plus
[decision 0230](../../../decisions/0230_grouped_pattern_binders.md).
Both use OxCaml 5.4.0-ox9 and Dune 3.22.2 on an Apple M2 Max with macOS 26.6.2.

All 2,919 corpus outcomes match, with 510 files accepted and no incomplete
checks. `Data.Product.Properties` parses the two hidden pattern aliases at
line 73. It next reaches a `refl` pattern on record fields at line 75,
which is the first diagnostic for 131 standard library roots.

Fresh-process Hyperfine 2.0.0 samples use a warm filesystem cache, three
warmups and 15 samples per lane in each order. Median instruction counts
differ by at most 0.05% and median peak RSS differences stay below 0.04 MiB.

| Module | Forward median ms | Reverse median ms |
| --- | ---: | ---: |
| `Data.Nat.Base` | 27.28 / 26.66 | 27.09 / 26.41 |
| `Function.Bundles` | 59.02 / 59.39 | 59.10 / 58.96 |
| `Algebra.Bundles` | 76.47 / 77.38 | 77.48 / 76.90 |

[All 180 samples](samples.csv)
