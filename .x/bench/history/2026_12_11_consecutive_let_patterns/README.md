# Consecutive let patterns

Compare release builds of `4f6bf17` and that revision plus
[decision 0251](../../../decisions/0251_separate_consecutive_let_patterns.md).
Both use OxCaml 5.4.0-ox9 and Dune 3.22.2 on an Apple M2 Max with macOS
26.6.2.

The compatibility runner checks 2,919 pinned files. The candidate
accepts 596, twelve more than the baseline. The standard library
rises from 543 to 555 of 1,187. Both
`Relation.Binary.Lattice.Properties` and its reexport modules under
`Relation.Binary.Properties` now check `BoundedLattice`,
`DistributiveLattice`, `HeytingAlgebra`, `JoinSemilattice`, `Lattice`,
and `MeetSemilattice`. All previously accepted files still check.
Both runs have zero incomplete results.

Controls use three warmups and 15 fresh samples per lane and order.
Median instructions differ by less than 0.1% and median peak RSS by
at most 48 KiB.

| Module | Forward median ms, baseline / candidate | Reverse median ms, baseline / candidate |
| --- | ---: | ---: |
| `Data.Nat.Base` | 27.83 / 26.89 | 26.13 / 26.71 |
| `Function.Bundles` | 58.27 / 58.14 | 58.38 / 58.51 |
| `Algebra.Bundles` | 78.03 / 78.64 | 78.11 / 78.81 |

[Standard library samples](stdlib_samples.csv).
