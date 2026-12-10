# Reusing checked irrelevant evidence

Compare release builds of `f9fc527` and that revision plus
[decision 0253](../../../decisions/0253_reuse_checked_irrelevant_evidence.md).
Both use OxCaml 5.4.0-ox9 and Dune 3.22.2 on an Apple M2 Max with macOS
26.6.2.

All 2,919 pinned files retain their outcomes. Both runs accept 597 files
and have zero incomplete results. The first error from
`Data.Fin.Properties` moves from an unsolved irrelevant argument
on line 274 to an unsolved result family at `uncurry` on line 699.

Controls use three warmups and 15 fresh samples per lane and order.
Median instructions rise by 0.2% or less. The largest rise in median
peak RSS is 96 KiB in `Algebra.Bundles`.

| Module | Forward median ms, baseline / candidate | Reverse median ms, baseline / candidate |
| --- | ---: | ---: |
| `Data.Nat.Base` | 26.95 / 27.62 | 26.08 / 26.07 |
| `Function.Bundles` | 59.86 / 58.87 | 58.81 / 58.06 |
| `Algebra.Bundles` | 78.56 / 78.26 | 78.81 / 79.37 |

[Standard library samples](stdlib_samples.csv).
