# Retrying constraints before generalizing

Compare release builds of `4e253d2` and that revision plus
[decision 0252](../../../decisions/0252_retry_constraints_before_generalizing.md).
Both use OxCaml 5.4.0-ox9 and Dune 3.22.2 on an Apple M2 Max with macOS
26.6.2.

Of the 2,919 pinned files, only `Categories.Category.Site` changes its
outcome. The candidate accepts 597 files, including 41 of the 502
agda-categories modules, and retains all previous successes. Neither
run has incomplete results.

Controls use three warmups and 15 fresh samples per lane and order.
Median instruction counts rise by 0.1–0.3% and median peak RSS
differs by at most 64 KiB.

| Module | Forward median ms, baseline / candidate | Reverse median ms, baseline / candidate |
| --- | ---: | ---: |
| `Data.Nat.Base` | 26.81 / 26.74 | 26.03 / 26.82 |
| `Function.Bundles` | 59.10 / 58.78 | 58.14 / 58.34 |
| `Algebra.Bundles` | 78.22 / 78.34 | 78.66 / 78.40 |

[Standard library samples](stdlib_samples.csv).
