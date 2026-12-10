# Trailing instance arguments in local definitions

[Decision 0278](../../../decisions/0278_expose_trailing_instances_to_where_definitions.md)
allows a local definition to use the clause's omitted instance. The
colocated proof checks with Agda 2.8.0 and agx. The first diagnostic in
`Data.Nat.DivMod` advances from the local definition at line 54 to the
partially applied lemma at line 170.

The previous agx rejects the colocated example because it cannot find
`Permit n`. All 2,919 pinned corpus outcomes are unchanged, with 623
accepted and zero incomplete. The first diagnostic advances for 135
standard-library files.

Release builds use OxCaml 5.4.0-ox9 and Dune 3.22.2 on an Apple M2 Max
with macOS 26.6.2. The baseline is `539af0f`. Each order uses three warmups
and fifteen measured processes per lane. Median instructions differ by
less than 0.1% and the largest median peak RSS difference is 224 KiB.

| Module | Forward median ms, baseline / candidate | Reverse median ms, baseline / candidate |
| --- | ---: | ---: |
| `Data.Nat.Base` | 26.42 / 26.17 | 27.01 / 26.45 |
| `Function.Bundles` | 59.74 / 59.71 | 60.17 / 58.59 |
| `Algebra.Bundles` | 82.62 / 80.05 | 80.14 / 78.50 |

[Standard-library samples](stdlib_samples.csv)
