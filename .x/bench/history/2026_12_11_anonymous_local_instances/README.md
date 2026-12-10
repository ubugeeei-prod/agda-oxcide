# Anonymous clause-local instances

Compare release builds of `4f3e9ce` and that revision plus
[decision 0247](../../../decisions/0247_resolve_anonymous_local_instances.md).
Both use OxCaml 5.4.0-ox9 and Dune 3.22.2 on an Apple M2 Max with macOS
26.6.2. The colocated Agda example passes Agda 2.8.0 and agx.
All 2,919 pinned corpus files retain their acceptance or rejection
outcome, with 574 accepted and zero incomplete.

Controls use three warmups and 15 fresh samples per lane and order.
Median instructions differ by 0.1% or less in all pairs. Median peak RSS
differs by 32 KiB or less.

| Module | Forward median ms, baseline / candidate | Reverse median ms, baseline / candidate |
| --- | ---: | ---: |
| `Data.Nat.Base` | 27.26 / 26.60 | 26.26 / 26.53 |
| `Function.Bundles` | 59.30 / 59.82 | 59.67 / 59.51 |
| `Algebra.Bundles` | 79.85 / 79.52 | 80.53 / 79.18 |

[Standard library samples](stdlib_samples.csv).
