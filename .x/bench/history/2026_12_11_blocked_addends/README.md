# Recovering addends when the other addend is rigid

[Decision 0270](../../../decisions/0270_distinguish_rigid_results_from_blocked_sums.md)
advances `Data.List.Properties` from the implicit argument at line 174 to the
rewrite in `foldr-cong` at line 608. The colocated source proof checks in
Agda 2.8.0 and agx.
The first diagnostic moves for 108 standard-library files. All 2,919 corpus
outcomes are unchanged, with 614 accepted and zero incomplete results.

Control builds use OxCaml 5.4.0-ox9 and Dune 3.22.2 on an Apple M2 Max with
macOS 26.6.2. Each order uses three warmups and fifteen measured processes
per lane. Median instructions differ by less than 0.1%, and median peak RSS
differs by at most 16 KiB.

| Module | Forward median ms, baseline / candidate | Reverse median ms, baseline / candidate |
| --- | ---: | ---: |
| `Data.Nat.Base` | 25.38 / 25.65 | 25.38 / 25.45 |
| `Function.Bundles` | 57.00 / 56.89 | 56.79 / 57.50 |
| `Algebra.Bundles` | 76.49 / 76.39 | 76.41 / 76.20 |

[Standard library samples](stdlib_samples.csv)
