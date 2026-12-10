# Known heads and returned arguments

Compare release builds of `3658eba` and that revision plus
[decision 0224](../../../decisions/0224_mixed_clause_result_heads.md).
Both use OxCaml 5.4.0-ox9 and Dune 3.22.2 on an Apple M2 Max with macOS 26.6.2.

All 2,919 corpus outcomes match, with 477 files accepted and no incomplete
checks. `Data.Nat.Properties` now infers the implicit addend at line 654.
Its next diagnostic is an instance conflict at line 933, the first
diagnostic for 140 standard library roots.

Fresh-process Hyperfine 2.0.0 samples use a warm filesystem cache, three
warmups and 15 samples per lane in each order. Median instruction counts
differ by at most 0.04% and median peak RSS differences stay within 0.15 MiB.

| Module | Forward median ms | Reverse median ms |
| --- | ---: | ---: |
| `Data.Nat.Base` | 26.51 / 26.65 | 26.88 / 26.43 |
| `Function.Bundles` | 61.88 / 60.68 | 59.71 / 59.31 |
| `Algebra.Bundles` | 75.82 / 76.15 | 76.49 / 75.83 |

[All 180 samples](samples.csv)
