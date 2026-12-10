# Consecutive with groups

Compare release builds of `d35277f` and that revision plus
[decision 0223](../../../decisions/0223_consecutive_with_groups.md).
Both use OxCaml 5.4.0-ox9 and Dune 3.22.2 on an Apple M2 Max with macOS 26.6.2.

All 2,919 corpus outcomes match, with 477 files accepted and no incomplete
checks. `Data.List.Properties` parses past the consecutive `with` groups
at lines 1674–1675. It next reaches a type inference diagnostic in its
import `Data.Nat.Properties` at line 654, the first diagnostic for 140
standard library roots.

Fresh-process Hyperfine 2.0.0 samples use a warm filesystem cache, three
warmups and 15 samples per lane in each order. Median instruction counts
differ by at most 0.13% and median peak RSS differences stay within 0.35 MiB.

| Module | Forward median ms | Reverse median ms |
| --- | ---: | ---: |
| `Data.Nat.Base` | 27.16 / 27.30 | 26.78 / 26.64 |
| `Function.Bundles` | 60.21 / 59.56 | 59.35 / 60.58 |
| `Algebra.Bundles` | 76.02 / 76.52 | 77.17 / 75.70 |

[All 180 samples](samples.csv)
