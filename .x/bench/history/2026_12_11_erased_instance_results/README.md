# Erased instance search after comparing the result

[Decision 0279](../../../decisions/0279_check_erased_instances_after_application_results.md)
allows the expected result of a partial application to determine an erased
instance index before evidence is requested. Both Agda 2.8.0 and agx check
the colocated proof. The previous agx rejects it with unresolved local
indices.

All 2,919 pinned corpus outcomes are unchanged, with 623 accepted and
zero incomplete results. The first diagnostic in `Data.Nat.DivMod`
advances from line 170 to line 264 for 135 standard-library files.

Release builds use OxCaml 5.4.0-ox9 and Dune 3.22.2 on an Apple M2 Max
with macOS 26.6.2. The baseline is `fcf073b`. Each order uses three warmups
and fifteen measured processes per lane. The largest median instruction
increase is 0.29% on `Data.Nat.Base`. Median peak RSS is unchanged or
lower on the controls.

| Module | Forward median ms, baseline / candidate | Reverse median ms, baseline / candidate |
| --- | ---: | ---: |
| `Data.Nat.Base` | 26.33 / 27.21 | 26.37 / 26.92 |
| `Function.Bundles` | 59.77 / 59.34 | 58.58 / 60.11 |
| `Algebra.Bundles` | 79.16 / 79.69 | 80.03 / 76.77 |

[Standard-library samples](stdlib_samples.csv)
