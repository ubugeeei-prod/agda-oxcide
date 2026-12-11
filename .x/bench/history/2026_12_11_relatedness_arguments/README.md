# Inferring arguments in relatedness proofs

[Decision 0298](../../../decisions/0298_infer_relatedness_arguments.md)
allows all 162 definitions of `Function.Related.Propositional` to check.
Executable cases cover signature levels after a constructor match,
unique and ambiguous enumeration inputs, and module arguments inferred
from their use in the body.

Six modules change from rejected to accepted, with four in the Agda
standard library and two in agda-categories. The pinned corpus accepts
761 of 2,919 modules with zero incomplete results. The standard library
accepts 660 of 1,187 modules and agda-categories accepts 100 of 502.

Release builds use OxCaml 5.4.0-ox9 and Dune 3.22.2 on an Apple M2 Max
with macOS 26.6.2. The baseline is `a6c1330`. Each order uses three
warmups and fifteen measured processes per lane. Median instructions
change by less than 0.04% on the three controls.

| Module | Forward median ms, baseline / candidate | Reverse median ms, baseline / candidate |
| --- | ---: | ---: |
| `Data.Nat.Base` | 25.46 / 25.56 | 26.29 / 27.27 |
| `Function.Bundles` | 56.76 / 57.98 | 60.94 / 60.32 |
| `Algebra.Bundles` | 77.02 / 76.66 | 80.08 / 76.55 |

[Standard-library samples](stdlib_samples.csv)
