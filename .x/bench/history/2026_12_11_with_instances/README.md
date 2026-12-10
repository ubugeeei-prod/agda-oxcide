# Instance arguments in with clauses

Compare release builds of `13e963e` and that revision plus
[decision 0260](../../../decisions/0260_keep_instance_arguments_in_with_clauses.md).
Both use OxCaml 5.4.0-ox9 and Dune 3.22.2 on an Apple M2 Max with macOS
26.6.2.

`Data.Integer.Base` checks and reports 75 definitions. It is the
only changed outcome across the 2,919 files. The standard library
accepts 558 of 1,187, and the combined corpus accepts 603. Both runs
have zero incomplete results.

Controls use three warmups and fifteen measured processes per lane
and order. Median instructions differ by less than 0.1% and median
peak RSS by at most 16 KiB.

| Module | Forward median ms, baseline / candidate | Reverse median ms, baseline / candidate |
| --- | ---: | ---: |
| `Data.Nat.Base` | 26.73 / 25.99 | 26.71 / 27.55 |
| `Function.Bundles` | 58.34 / 59.01 | 58.41 / 59.06 |
| `Algebra.Bundles` | 78.70 / 79.22 | 79.69 / 78.42 |

[Standard library samples](stdlib_samples.csv).
