# Untyped irrelevant binders

[Decision 0304](../../../decisions/0304_parse_untyped_irrelevant_binders.md)
preserves irrelevance in domain-free binders. The reduced source checks
with Agda 2.8.0. The native tests also reject returning an inferred
irrelevant variable in a relevant position.

`Data.Vec.Relation.Binary.Equality.Cast` moves from a parse error to 17
checked definitions. The standard library accepts 669 of 1,187 modules.
The five fixtures accept 770 of 2,919 modules with zero incomplete
checks. Every other outcome matches `99f1028`.

Release builds use OxCaml 5.4.0-ox9 and Dune 3.22.2 on an Apple M2 Max
with macOS 26.6.2. Each order uses three warmups and fifteen measured
fresh processes per lane. Median instructions differ by less than 0.03%
and peak RSS by at most 32 KiB across the controls.

| Module | Forward median ms, baseline / candidate | Reverse median ms, baseline / candidate |
| --- | ---: | ---: |
| `Data.Nat.Base` | 26.77 / 27.01 | 26.35 / 26.75 |
| `Function.Bundles` | 59.57 / 58.81 | 60.27 / 59.26 |
| `Algebra.Bundles` | 79.47 / 79.11 | 80.30 / 81.58 |

[Standard-library samples](stdlib_samples.csv)
