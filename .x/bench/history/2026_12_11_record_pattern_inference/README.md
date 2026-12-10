# Inferring record pattern binder types

Compare release builds of `d1ea66a` and that revision plus
[decision 0256](../../../decisions/0256_infer_record_types_for_pattern_binders.md).
Both use OxCaml 5.4.0-ox9 and Dune 3.22.2 on an Apple M2 Max with macOS
26.6.2.

All 2,919 pinned files keep their outcomes, with 600 accepted and zero
incomplete. The colocated let-bound record pattern lambda passes both
Agda 2.8.0 and agx.

Controls use three warmups and 15 fresh samples per lane and order.
Median instructions differ by less than 0.1% and median peak RSS by
at most 80 KiB.

| Module | Forward median ms, baseline / candidate | Reverse median ms, baseline / candidate |
| --- | ---: | ---: |
| `Data.Nat.Base` | 25.37 / 25.42 | 26.60 / 26.37 |
| `Function.Bundles` | 56.74 / 57.06 | 58.48 / 58.62 |
| `Algebra.Bundles` | 76.17 / 76.83 | 78.24 / 76.61 |

[Standard library samples](stdlib_samples.csv).
