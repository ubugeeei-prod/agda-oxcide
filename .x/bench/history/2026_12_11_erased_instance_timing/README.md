# Checking erased instances after their indices

Compare release builds of `004077b` and that revision plus
[decision 0227](../../../decisions/0227_erased_instance_check_order.md).
Both use OxCaml 5.4.0-ox9 and Dune 3.22.2 on an Apple M2 Max with macOS 26.6.2.

All 2,919 corpus outcomes match, with 477 files accepted and no incomplete
checks. `Data.Nat.Properties` now checks the recursive call at line 1660.
The next diagnostic is at the overloaded constructor section at line 2247.

Fresh-process Hyperfine 2.0.0 samples use a warm filesystem cache, three
warmups and 15 samples per lane in each order. Median instruction counts
increase by 0.03–0.07% and median peak RSS increases by 0.06–0.13 MiB.

| Module | Forward median ms | Reverse median ms |
| --- | ---: | ---: |
| `Data.Nat.Base` | 26.04 / 25.79 | 26.49 / 27.25 |
| `Function.Bundles` | 58.90 / 59.03 | 58.75 / 58.94 |
| `Algebra.Bundles` | 76.18 / 76.47 | 76.46 / 75.82 |

[All 180 samples](samples.csv)
