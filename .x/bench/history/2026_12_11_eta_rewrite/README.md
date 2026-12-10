# Matching eta-expanded functions in rewrites

[Decision 0271](../../../decisions/0271_compare_eta_expansions_in_abstraction.md)
advances `Data.List.Properties` from the rewrite in `foldr-cong` at line
608 to the constraint in `take-suc` at line 1043. The colocated proof
checks with both Agda 2.8.0 and agx. The previous agx build rejects it.
The first diagnostic moves for 108 standard-library files. All 2,919 corpus
outcomes are unchanged, with 614 accepted and zero incomplete results.

Control builds use OxCaml 5.4.0-ox9 and Dune 3.22.2 on an Apple M2 Max
with macOS 26.6.2. The baseline is `ee134b1`. Each order uses three warmups
and fifteen measured processes per lane. Median instruction counts differ
by less than 0.1%, and median peak RSS differs by at most 64 KiB.

| Module | Forward median ms, baseline / candidate | Reverse median ms, baseline / candidate |
| --- | ---: | ---: |
| `Data.Nat.Base` | 26.76 / 26.60 | 26.84 / 26.18 |
| `Function.Bundles` | 59.49 / 58.91 | 59.25 / 58.92 |
| `Algebra.Bundles` | 79.80 / 78.43 | 78.14 / 78.55 |

[Standard library samples](stdlib_samples.csv)
