# Named modules from matched clauses

[Decision 0267](../../../decisions/0267_export_named_modules_from_matched_clauses.md)
advances `Data.Fin.Properties` from its named clause module at line 1091 to
the implicit argument of `inject!` at line 1161. The colocated source proofs
check in both Agda 2.8.0 and agx.
The first diagnostic advances for 149 standard library files. All 2,919
corpus outcomes are unchanged, with 604 accepted and zero incomplete.

The controls compare release builds of `32057a9` with the declaration change.
Both use OxCaml 5.4.0-ox9 and Dune 3.22.2 on an Apple M2 Max with macOS 26.6.2.
Each order uses three warmups and fifteen measured processes per lane.
Median instructions differ by less than 0.1%, and median peak RSS differs
by at most 64 KiB. `Data.Nat.Base` is 1.8–2.8% slower by elapsed median and
has nearly identical instruction counts.

| Module | Forward median ms, baseline / candidate | Reverse median ms, baseline / candidate |
| --- | ---: | ---: |
| `Data.Nat.Base` | 26.20 / 26.94 | 26.38 / 26.86 |
| `Function.Bundles` | 58.43 / 58.29 | 59.17 / 58.30 |
| `Algebra.Bundles` | 79.44 / 79.06 | 79.19 / 79.47 |

[Standard library samples](stdlib_samples.csv)
