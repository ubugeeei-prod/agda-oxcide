# Inferring types for nested pattern lambdas

[Decision 0301](../../../decisions/0301_check_nested_pattern_lambdas_after_family_inference.md)
lets a dependent composition determine the type of a pattern lambda
inside its operand. Agda 2.8.0 checks the reduced source. The executable
regression also checks that the composed function computes its result.

`Data.Sum.Function.Setoid` checks all 23 definitions. It and
`Data.Sum.Function.Propositional` change from rejected to accepted.
The standard library accepts 668 of 1,187 modules. The full corpus
accepts 769 of 2,919 modules with zero incomplete results.

Release builds use OxCaml 5.4.0-ox9 and Dune 3.22.2 on an Apple M2 Max
with macOS 26.6.2. The baseline is `1b10e3a`. Each order uses three
warmups and fifteen measured processes per lane. Median instructions
change by less than 0.04% on the three controls.

| Module | Forward median ms, baseline / candidate | Reverse median ms, baseline / candidate |
| --- | ---: | ---: |
| `Data.Nat.Base` | 26.86 / 27.04 | 26.33 / 26.42 |
| `Function.Bundles` | 61.69 / 59.47 | 59.28 / 58.54 |
| `Algebra.Bundles` | 80.37 / 78.85 | 78.83 / 79.35 |

[Standard-library samples](stdlib_samples.csv)
