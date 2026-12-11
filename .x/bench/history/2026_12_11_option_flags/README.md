# Option flags without polymorphic comparison

`Options.raw` and `Options.assigned` found a flag in the list of assigned
options with `List.assoc_opt`. That function compares keys with the runtime's
polymorphic comparison, one C call per assigned flag, on every read of an
option. Checks read options often: `--without-K`, for example, is read for each
termination group and each guardedness decision. A Callgrind profile of the
three-module batch at `c060c32` attributed 1.1% of instructions to
`compare_val`, much of it reached from `Options.value`. Flags are constant
constructors, so a search typed at `flag` compares integers.

Release builds of `agda-oxcide/bin/agx.exe` at `c060c32` and with this
change ran on a dedicated Blacksmith testbox, measured as in the
[variable operand comparison](../2026_12_11_variable_operands/README.md):

| Workload | Instructions M, before / after | Change | Task clock ms, before / after |
| --- | ---: | ---: | ---: |
| `Data/Nat/Properties.agda` | 2,390.2 / 2,372.8 | −0.73% | 165.1 / 164.1 |
| `Data/Nat/Properties`, `Function/Bundles`, `Algebra/Bundles` | 3,272.9 / 3,245.7 | −0.83% | 219.7 / 221.8 |
| `Algebra/Lattice/Properties/BooleanAlgebra.agda` | 1,390.5 / 1,380.9 | −0.69% | — |
| `Data/List/Properties.agda` | 4,052.8 / 4,027.1 | −0.64% | — |

The task clock medians of 9 alternating runs differ by less than their
spread. Peak RSS is unchanged. Every workload gave the same stdout,
diagnostics, and exit status with both builds. All 1,187 standard-library
modules, one per process, gave identical output and exit status: 868 exit 0
and 319 exit 1. The elaboration tests and the feature-case parity suite
pass.

[Instruction samples](instructions.csv) · [Task-clock samples](task_clock.csv)
