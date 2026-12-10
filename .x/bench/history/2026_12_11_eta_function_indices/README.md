# Eta-expanded function indices

Compare release builds of `7f90176` and that revision plus
[decision 0229](../../../decisions/0229_eta_function_indices.md).
Both use OxCaml 5.4.0-ox9 and Dune 3.22.2 on an Apple M2 Max with macOS 26.6.2.

The corpus now accepts 510 of 2,919 files and 472 of 1,187 standard library
files. It retains all previous acceptances and completes every check. New
acceptances include both `Axiom.Extensionality.Propositional` and
`Axiom.Extensionality.Heterogeneous`. `Data.List.Properties` now advances
to a shared binder with patterns in its import `Data.Product.Properties`,
the first diagnostic for 116 standard library roots.

Fresh-process Hyperfine 2.0.0 samples use a warm filesystem cache, three
warmups and 15 samples per lane in each order. Median instruction counts
differ by at most 0.07% and median peak RSS differences stay within 0.07 MiB.

| Module | Forward median ms | Reverse median ms |
| --- | ---: | ---: |
| `Data.Nat.Base` | 27.74 / 26.90 | 26.47 / 26.63 |
| `Function.Bundles` | 58.73 / 59.65 | 58.93 / 58.19 |
| `Algebra.Bundles` | 76.23 / 75.66 | 74.15 / 77.25 |

[All 180 samples](samples.csv)
