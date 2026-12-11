# Inferring result families before later lambdas

[Decision 0296](../../../decisions/0296_infer_families_before_later_lambdas.md)
allows a dependent application's expected result to constrain a later
lambda. An executable regression checks a `zip` application and computes
its first component. Agda 2.8.0 independently accepts the same pattern.

The pinned corpus gains three standard-library modules, including all
15 definitions of `Data.Product.Function.NonDependent.Setoid`. The
standard library accepts 656 of 1,187 modules. The full corpus accepts
755 of 2,919 with zero incomplete results.

Release builds use OxCaml 5.4.0-ox9 and Dune 3.22.2 on an Apple M2 Max
with macOS 26.6.2. The baseline is `a2f99bc`. Each order uses three
warmups and fifteen measured processes per lane. Median instructions
change by less than 0.09% on the three controls.

| Module | Forward median ms, baseline / candidate | Reverse median ms, baseline / candidate |
| --- | ---: | ---: |
| `Data.Nat.Base` | 26.62 / 27.27 | 26.36 / 27.11 |
| `Function.Bundles` | 59.16 / 58.36 | 59.77 / 58.62 |
| `Algebra.Bundles` | 80.31 / 78.60 | 80.55 / 79.86 |

[Standard-library samples](stdlib_samples.csv)
