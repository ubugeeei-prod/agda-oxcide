# Independent parameters in public imports

[Decision 0294](../../../decisions/0294_keep_public_import_parameters_independent.md)
preserves independent parameters across `open import … public`. The
executable test checks the enclosing module's named arguments and applies
the re-exported definition to its own argument.

Nineteen list and vector modules change from rejected to accepted in the
pinned corpus. The standard library now accepts 649 of 1,187 modules,
including all four definitions of `Data.List.Relation.Unary.Unique.Setoid`.
The full corpus accepts 748 of 2,919 modules with zero incomplete results.

Release builds use OxCaml 5.4.0-ox9 and Dune 3.22.2 on an Apple M2 Max
with macOS 26.6.2. The baseline is `e96eaa5`. Each order uses three
warmups and fifteen measured processes per lane. Median instructions
change by less than 0.05% on the three controls.

| Module | Forward median ms, baseline / candidate | Reverse median ms, baseline / candidate |
| --- | ---: | ---: |
| `Data.Nat.Base` | 26.50 / 27.41 | 27.23 / 27.11 |
| `Function.Bundles` | 59.18 / 58.68 | 59.74 / 59.60 |
| `Algebra.Bundles` | 78.94 / 79.44 | 79.52 / 79.16 |

[Standard-library samples](stdlib_samples.csv)
