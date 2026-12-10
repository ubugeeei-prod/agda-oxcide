# Successor results in addition inference

Compare release builds of `5fc8fce` and that revision plus
[decision 0226](../../../decisions/0226_successor_sum_inference.md).
Both use OxCaml 5.4.0-ox9 and Dune 3.22.2 on an Apple M2 Max with macOS 26.6.2.

All 2,919 corpus outcomes match, with 477 files accepted and no incomplete
checks. `Data.Nat.Properties` infers the hidden addend at line 983 and next
reaches an instance goal with an unresolved index at line 1660. The latter
is the first diagnostic for 140 standard library roots.

Fresh-process Hyperfine 2.0.0 samples use a warm filesystem cache, three
warmups and 15 samples per lane in each order. Median instruction counts
differ by at most 0.04% and median peak RSS differences stay below 0.04 MiB.

| Module | Forward median ms | Reverse median ms |
| --- | ---: | ---: |
| `Data.Nat.Base` | 26.56 / 26.39 | 27.03 / 26.64 |
| `Function.Bundles` | 58.92 / 58.94 | 59.06 / 59.48 |
| `Algebra.Bundles` | 75.77 / 76.06 | 75.82 / 77.25 |

[All 180 samples](samples.csv)
