# Checking a final dependent operand before functions

[Decision 0286](../../../decisions/0286_check_a_final_dependent_operand_before_functions.md)
checks a dependent sum eliminator's final variable before its waiting
branches. The colocated proof computes from a function with implicit
arguments in Agda 2.8.0 and agx. The previous agx rejects the scrutinee
because it inferred an explicit function type for that operand.

Of 2,919 corpus outcomes, seven change from rejected to accepted,
including `Relation.Binary.Construct.Intersection` (164 definitions),
three list relation modules, and three vector relation modules. The
standard library accepts 590 of 1,187 modules. The full corpus accepts
638, with zero incomplete results.

Release builds use OxCaml 5.4.0-ox9 and Dune 3.22.2 on an Apple M2 Max
with macOS 26.6.2. The code baseline is `5f61472`. Each order uses three
warmups and fifteen measured processes per lane. Median instructions
change by -0.10% to +0.14%. An upstream Agda benchmark was running during
these control measurements.

| Module | Forward median ms, baseline / candidate | Reverse median ms, baseline / candidate |
| --- | ---: | ---: |
| `Data.Nat.Base` | 26.63 / 26.41 | 26.35 / 26.57 |
| `Function.Bundles` | 58.05 / 59.03 | 59.37 / 59.80 |
| `Algebra.Bundles` | 79.76 / 78.51 | 79.92 / 78.36 |

[Standard-library samples](stdlib_samples.csv)
