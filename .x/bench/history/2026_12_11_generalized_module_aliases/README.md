# Generalizing opened module references

Compare release builds of `828a88e` and that revision plus
[decision 0248](../../../decisions/0248_generalize_opened_module_references.md).
Both use OxCaml 5.4.0-ox9 and Dune 3.22.2 on an Apple M2 Max with macOS
26.6.2.

The compatibility runner checks all 2,919 pinned files. The candidate
accepts 583, nine more than the baseline. Every newly accepted module
belongs to the standard library, which rises from 533 to 542 of 1,187.
Each previously accepted file still checks and neither run has incomplete
results.

- `Data.List.Effectful.Foldable`
- `Data.Sum.Algebra`
- `Data.Vec.Effectful.Foldable`
- `Effect.Foldable`
- `Function.Properties.Bijection`
- `Function.Properties.Injection`
- `Function.Properties.Inverse`
- `Function.Properties.RightInverse`
- `Function.Properties.Surjection`

Controls use three warmups and 15 fresh samples per lane and order.
Median instructions differ by less than 0.15% and median peak RSS by
at most 80 KiB.

| Module | Forward median ms, baseline / candidate | Reverse median ms, baseline / candidate |
| --- | ---: | ---: |
| `Data.Nat.Base` | 26.50 / 26.15 | 26.79 / 26.99 |
| `Function.Bundles` | 59.05 / 58.89 | 59.49 / 59.24 |
| `Algebra.Bundles` | 79.17 / 80.00 | 80.04 / 78.70 |

[Standard library samples](stdlib_samples.csv).
