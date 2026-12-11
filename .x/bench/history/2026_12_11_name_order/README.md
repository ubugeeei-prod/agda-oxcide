# Name order without a runtime call

Scope maps (`Scope.Names`) ordered their keys with `String.compare`, an
external call to the runtime's `caml_string_compare`. That function reads
both lengths through `caml_string_length` and calls `memcmp`. A Callgrind
profile of the three-module batch at `5dab95f` put `caml_string_compare`,
`memcmp`, `caml_string_length`, and `caml_string_equal` at about 4% of
retired instructions together. The callers were scope lookups in operator
classification, imports, local contexts, and head resolution. Names are short
and usually differ in their first bytes, so the call costs more than the
comparison.

`Scope.compare_names` returns the same order without leaving OCaml. Physically
equal strings compare equal at once. Otherwise it compares bytes as unsigned
values up to the shorter length, and then compares lengths. `Map` reads only
the sign. A new test compares its sign with `String.compare` on boundary
strings: the empty string, a proper prefix, a NUL byte, and bytes above 127.
It also checks that a copy compares equal to its original.

## Method

Release builds of `agda-oxcide/bin/agx.exe` at `2d6544c` and with this
change, measured on a dedicated Blacksmith testbox as in the
[variable operand comparison](../2026_12_11_variable_operands/README.md):
Valgrind `cachegrind` instruction counts, and `perf stat -e task-clock`
medians of 11 alternating runs.

| Workload | Instructions M, before / after | Change | Task clock ms, before / after |
| --- | ---: | ---: | ---: |
| `Data/Nat/Properties.agda` | 2,396.2 / 2,365.8 | −1.3% | 169.6 / 165.5 |
| `Data/Nat/Properties`, `Function/Bundles`, `Algebra/Bundles` | 3,246.0 / 3,205.5 | −1.2% | 226.0 / 223.3 |
| `Algebra/Lattice/Properties/BooleanAlgebra.agda` | 1,390.4 / 1,373.4 | −1.2% | — |
| agda-categories `Categories/2-Category.agda` | 5,022.9 / 4,993.5 | −0.6% | 296.2 / 287.6 |

Peak RSS stayed within 1.3 MiB. Every workload gave the same stdout,
diagnostics, and exit status with both builds. All 1,187 standard-library
modules, one per process, gave identical output and exit status: 844 exit 0
and 343 exit 1. The scope tests and the feature-case parity suite pass.

[Instruction samples](instructions.csv) · [Task-clock samples](task_clock.csv)
