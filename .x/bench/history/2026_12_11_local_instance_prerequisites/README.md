# Local instance prerequisites

[Decision 0284](../../../decisions/0284_check_local_instance_prerequisites.md)
supports local instances whose erased prerequisites determine hidden
indices. The colocated proof checks with Agda 2.8.0 and agx. Executable
checks reject missing and competing evidence and detect cyclic searches.

One of the 2,919 pinned corpus outcomes changes from rejected to accepted.
All 121 definitions of `Data.Nat.DivMod` now check. The standard library
accepts 577 of 1,187 modules. The full corpus accepts 625, with zero
incomplete results. The largest remaining group, 123 standard-library
roots, stops at `Data.Nat.Divisibility:95`.

Release builds use OxCaml 5.4.0-ox9 and Dune 3.22.2 on an Apple M2 Max
with macOS 26.6.2. The baseline is `1035c59`. Each order uses three warmups
and fifteen measured processes per lane. Median instructions change by
less than 0.1% on these controls.

| Module | Forward median ms, baseline / candidate | Reverse median ms, baseline / candidate |
| --- | ---: | ---: |
| `Data.Nat.Base` | 26.98 / 27.18 | 26.85 / 26.47 |
| `Function.Bundles` | 58.71 / 59.29 | 59.53 / 59.24 |
| `Algebra.Bundles` | 79.33 / 79.96 | 79.33 / 79.26 |

[Standard-library samples](stdlib_samples.csv)
