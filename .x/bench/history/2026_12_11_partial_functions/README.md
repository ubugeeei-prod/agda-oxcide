# Converting partially applied definitions

[Decision 0269](../../../decisions/0269_compare_partially_applied_definitions.md)
advances `Data.Nat.GeneralisedArithmetic` past the comparison of partially
applied composition operators and checks all 16 definitions. The colocated
iterator proof also checks with Agda 2.8.0.
`Data.Nat.GeneralisedArithmetic` is the only newly accepted file. The pinned
corpus accepts 614 of 2,919 files, with zero incomplete results and no lost
acceptances.

Compare release builds of `a126006` and that revision plus the conversion
rule. Both use OxCaml 5.4.0-ox9 and Dune 3.22.2 on an Apple M2 Max with macOS
26.6.2. Three warmups precede fifteen measured processes per lane and order.
Median instructions differ by less than 0.1%, and median peak RSS differs by
at most 80 KiB across the controls.

| Module | Forward median ms, baseline / candidate | Reverse median ms, baseline / candidate |
| --- | ---: | ---: |
| `Data.Nat.Base` | 26.17 / 26.00 | 27.54 / 27.81 |
| `Function.Bundles` | 58.40 / 58.69 | 60.16 / 58.43 |
| `Algebra.Bundles` | 78.24 / 78.68 | 78.45 / 79.59 |

[Standard library samples](stdlib_samples.csv)
