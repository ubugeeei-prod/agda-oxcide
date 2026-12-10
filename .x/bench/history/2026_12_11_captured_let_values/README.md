# Local values in generalized signatures

[Decision 0272](../../../decisions/0272_expose_let_values_in_generalized_signatures.md)
checks the `take-suc` proof in standard library v2.4. The colocated
examples check with Agda 2.8.0 and agx, and the previous agx rejects the
first example with an unsolved constraint.

Of 2,919 pinned files, 615 pass and zero are incomplete. The standard
library adds `Data.List.Membership.Propositional.Properties.Core`, for
567 of 1,187 modules. No prior passing result was lost. For the 108 files
that previously stopped at `take-suc`, the first diagnostic is now in
`Data.Nat.DivMod.Core` at line 257.

Release builds use OxCaml 5.4.0-ox9 and Dune 3.22.2 on an Apple M2 Max
with macOS 26.6.2. The baseline is `7b7a0d4`. Each order uses three warmups
and fifteen measured processes per lane. Median instruction counts differ
by less than 0.1%. Median peak RSS is equal or lower across the controls.

| Module | Forward median ms, baseline / candidate | Reverse median ms, baseline / candidate |
| --- | ---: | ---: |
| `Data.Nat.Base` | 26.02 / 25.67 | 26.75 / 26.34 |
| `Function.Bundles` | 57.30 / 57.69 | 57.63 / 57.52 |
| `Algebra.Bundles` | 77.39 / 77.47 | 77.43 / 77.15 |

[Standard library samples](stdlib_samples.csv)
