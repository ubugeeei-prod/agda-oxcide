# Checking dependent pattern lambdas after the application result

Compare release builds of `8d0126a` and that revision plus
[decision 0250](../../../decisions/0250_check_dependent_pattern_lambdas_after_result.md).
Both use OxCaml 5.4.0-ox9 and Dune 3.22.2 on an Apple M2 Max with macOS
26.6.2.

All 2,919 files retain their outcome, with 584 accepted and zero
incomplete. `Data.Fin.Properties` passes the pattern lambdas at line 84
and stops at an unsolved irrelevant argument at line 274.

Controls use three warmups and 15 fresh samples per lane and order.
Median instructions differ by less than 0.1%. Median peak RSS rises
by at most 368 KiB for `Algebra.Bundles` and by at most 48 KiB for the
other modules.

| Module | Forward median ms, baseline / candidate | Reverse median ms, baseline / candidate |
| --- | ---: | ---: |
| `Data.Nat.Base` | 26.65 / 26.37 | 25.91 / 25.99 |
| `Function.Bundles` | 58.09 / 58.67 | 58.38 / 58.05 |
| `Algebra.Bundles` | 79.43 / 81.33 | 78.50 / 78.15 |

[Standard library samples](stdlib_samples.csv).
