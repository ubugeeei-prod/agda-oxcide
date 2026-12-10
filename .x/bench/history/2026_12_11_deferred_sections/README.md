# Checking sections against the application result

Compare release builds of `acef877` and that revision plus
[decision 0249](../../../decisions/0249_check_sections_against_the_application_result.md).
Both use OxCaml 5.4.0-ox9 and Dune 3.22.2 on an Apple M2 Max with macOS
26.6.2.

`Data.Product.Algebra` checks and reports 106 definitions. It is the
only outcome that changes across the 2,919 pinned files. The standard
library accepts 543 of 1,187 and the combined corpus accepts 584, with
zero incomplete.

Controls use three warmups and 15 fresh samples per lane and order.
Median instructions rise 0.6–0.7% for `Data.Nat.Base` and less than 0.25%
for the other roots. Median peak RSS rises by 32 KiB for `Data.Nat.Base`
and at most 80 KiB for `Function.Bundles`. `Algebra.Bundles` has the
same median peak.

| Module | Forward median ms, baseline / candidate | Reverse median ms, baseline / candidate |
| --- | ---: | ---: |
| `Data.Nat.Base` | 26.70 / 25.95 | 26.69 / 26.13 |
| `Function.Bundles` | 59.41 / 59.95 | 58.44 / 58.13 |
| `Algebra.Bundles` | 79.21 / 79.15 | 79.80 / 80.10 |

[Standard library samples](stdlib_samples.csv).
