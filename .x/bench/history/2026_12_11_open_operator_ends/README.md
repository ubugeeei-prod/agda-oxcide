# Operator sections with open ends

[Decision 0281](../../../decisions/0281_check_operator_sections_with_open_ends.md)
supports `_∙[ 2 ]_` both as a checked argument and when applied. The
colocated proofs compute the same natural in Agda 2.8.0 and agx. The
baseline fails to parse the checked argument.

Of the 2,919 pinned corpus outcomes, one changes from rejected to accepted,
`Algebra.Properties.Semiring.Exp.TailRecursiveOptimised`. The standard
library now accepts 576 of 1,187 modules. The full corpus accepts 624, with
zero incomplete results.

Release builds use OxCaml 5.4.0-ox9 and Dune 3.22.2 on an Apple M2 Max
with macOS 26.6.2. The baseline is `bed3e39`. Each order uses three warmups
and fifteen measured processes per lane. Median instructions change by
-1.6% to +0.6% on the three controls. The corpus run overlapped with these
samples.

| Module | Forward median ms, baseline / candidate | Reverse median ms, baseline / candidate |
| --- | ---: | ---: |
| `Data.Nat.Base` | 28.46 / 27.78 | 27.86 / 27.67 |
| `Function.Bundles` | 62.14 / 60.24 | 62.16 / 61.25 |
| `Algebra.Bundles` | 81.51 / 81.12 | 81.52 / 80.49 |

[Standard-library samples](stdlib_samples.csv)
