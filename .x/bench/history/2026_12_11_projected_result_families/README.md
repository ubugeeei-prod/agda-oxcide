# Result families over an explicit projected argument

[Decision 0266](../../../decisions/0266_scope_result_families_to_a_projected_argument.md)
advances `Data.Fin.Properties` from the unsolved result family at line 1083
to its named clause module at line 1091. The first diagnostic moves for 149
standard library files. All 2,919 corpus outcomes match `9629bf8`, with 604
accepted and zero incomplete results.

Release builds use OxCaml 5.4.0-ox9 and Dune 3.22.2 on an Apple M2 Max with
macOS 26.6.2. The standard library controls use three warmups and fifteen
processes per lane and order. Median instruction counts differ by less than
0.1%, and peak RSS medians by at most 32 KiB.

| Module | Forward median ms, baseline / candidate | Reverse median ms, baseline / candidate |
| --- | ---: | ---: |
| `Data.Nat.Base` | 25.18 / 25.43 | 26.46 / 26.05 |
| `Function.Bundles` | 57.03 / 56.98 | 59.10 / 57.08 |
| `Algebra.Bundles` | 76.16 / 76.27 | 76.85 / 76.47 |

[Standard library samples](stdlib_samples.csv)
