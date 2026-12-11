# The last binder of a curried lambda without a closure

`Eval.apply_body` applies a curried lambda by taking one argument per
binder into its environment. For the last binder, it built a closure record
only to pass it to `instantiate`, which immediately reads the body and
environment back out. A memory profile of `Data/Nat/Properties` attributed
1.9% of sampled minor-heap words to that record. `instantiate_body` takes
the environment and body directly and makes the same depth check as
`instantiate`.

Release builds of `agda-oxcide/bin/agx.exe` at `6424393` and with this
change ran on a dedicated Blacksmith testbox, measured as in the
[variable operand comparison](../2026_12_11_variable_operands/README.md)
with Valgrind `cachegrind` instruction counts:

| Workload | Instructions M, before / after | Change |
| --- | ---: | ---: |
| `Data/Nat/Properties.agda` | 2,372.2 / 2,362.7 | −0.40% |
| `Data/Nat/Properties`, `Function/Bundles`, `Algebra/Bundles` | 3,215.0 / 3,197.2 | −0.55% |
| `Algebra/Lattice/Properties/BooleanAlgebra.agda` | 1,376.1 / 1,372.9 | −0.23% |
| agda-categories `Categories/2-Category.agda` | 4,997.9 / 4,973.0 | −0.50% |

Peak RSS stayed within 1 MiB. Every workload gave the same stdout,
diagnostics, and exit status with both builds. All 1,187 standard-library
modules, one per process, gave identical output and exit status: 850 exit
0 and 337 exit 1. The core and feature-case tests pass.

[Instruction samples](instructions.csv)

## Variant not kept

The same comparison measured evaluating an application headed by a
postulate or datatype directly into its spine, without the temporary list of
operands. Before evaluating an application, the variant walked to the head
and read its definition. That extra work cost more than the list saved:
2,433.0 M instructions on `Data/Nat/Properties` (+2.6%), 3,286.6 M on the
three-module batch (+2.2%), 1,414.9 M on `BooleanAlgebra` (+2.8%), and
5,222.5 M on `2-Category` (+4.5%). Outputs were identical.
[Samples](rejected_neutral_spine.csv)
