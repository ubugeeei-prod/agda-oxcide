# Scope of inserted section operands

[Decision 0295](../../../decisions/0295_keep_section_operands_out_of_source_scope.md)
keeps a missing operand out of the scope of written operator parts and
other sections. Executable cases check nested addition and a second
section using the same spelling as the outer section.

Four standard-library modules change from rejected to accepted in the
pinned corpus. `Data.Nat.GCD.Lemmas` now checks all 36 definitions.
The standard library accepts 653 of 1,187 modules. The full corpus accepts
752 of 2,919 modules with zero incomplete results.

Release builds use OxCaml 5.4.0-ox9 and Dune 3.22.2 on an Apple M2 Max
with macOS 26.6.2. The baseline is `9c260af`. Each order uses three
warmups and fifteen measured processes per lane. Median instructions
change by less than 0.05% on the three controls.

| Module | Forward median ms, baseline / candidate | Reverse median ms, baseline / candidate |
| --- | ---: | ---: |
| `Data.Nat.Base` | 26.46 / 27.04 | 26.67 / 26.65 |
| `Function.Bundles` | 59.18 / 58.55 | 58.46 / 59.11 |
| `Algebra.Bundles` | 80.01 / 79.84 | 80.09 / 79.32 |

[Standard-library samples](stdlib_samples.csv)
