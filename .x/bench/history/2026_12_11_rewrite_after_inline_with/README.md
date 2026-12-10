# Rewriting after inline with

[Decision 0288](../../../decisions/0288_check_rewrites_after_inline_with.md)
lets a rewrite use equality evidence bound by the preceding inline group.
Agda 2.8.0 and agx compute the same proof. The previous agx rejects the
`rewrite` keyword there. Parser cases retain the rewrites and the next
inline group in source order.

Of 2,919 corpus outcomes, five change from rejected to accepted. These
include `Data.Fin.Permutation`, its transposition list module, and list
and vector permutation modules. The standard library accepts 606 of
1,187 modules. The full corpus accepts 654, with zero incomplete results.

Release builds use OxCaml 5.4.0-ox9 and Dune 3.22.2 on an Apple M2 Max
with macOS 26.6.2. The baseline is `213d8ad`. Each order uses three
warmups and fifteen measured processes per lane. Median instructions
change by less than 0.04% on these controls.

| Module | Forward median ms, baseline / candidate | Reverse median ms, baseline / candidate |
| --- | ---: | ---: |
| `Data.Nat.Base` | 27.18 / 26.62 | 26.36 / 26.90 |
| `Function.Bundles` | 59.42 / 58.94 | 59.81 / 59.53 |
| `Algebra.Bundles` | 79.26 / 79.13 | 79.76 / 79.79 |

[Standard-library samples](stdlib_samples.csv)
