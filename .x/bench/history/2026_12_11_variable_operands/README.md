# Variable operands without a call to the evaluator

`Eval.eval` begins every call with a stack-limit check, a poll, and a
dispatch on the term's tag: about fifteen x86-64 instructions before it
reaches the case for a variable. A Callgrind profile of
agda-categories `Categories/2-Category.agda` at `01a1e38` attributed
6.2% of retired instructions to that entry sequence. Most operands of an
application are variables, so the application cases now read a variable
operand from the environment directly and call `eval` only for other
terms. Arguments are still evaluated before the function, in the same order.

## Method

Both binaries are release builds of `agda-oxcide/bin/agx.exe` with the
pinned OxCaml `5.4.0-ox9`: `01a1e38` and the same tree with this change.
They ran on a dedicated Blacksmith testbox (`blacksmith-32vcpu-ubuntu-2404`,
AMD EPYC, Linux 6.6). The box exposes no hardware performance counters,
so instruction counts come from Valgrind 3.27.1 `cachegrind
--cache-sim=no`. Repeated runs of the same binary differed by at most
4 instructions in 2.4 G. CPU time is `perf stat -e task-clock` over 11
sequential alternating runs, reported as medians. Peak RSS comes from GNU
`time -f %M`. Each observation runs `agx check --jobs 1 --diagnostics
compact --color never` with the standard-library include, and the
agda-categories include for that workload. The default `space_overhead`
of 320 for one-shot checks applies. Fixtures are pinned at standard
library `2a5a0dec` and agda-categories `02be9337`.

| Workload | Instructions M, before / after | Change | Task clock ms, before / after | Peak RSS MiB, before / after |
| --- | ---: | ---: | ---: | ---: |
| `Data/Nat/Properties.agda` | 2,405.5 / 2,359.5 | −1.9% | 162.6 / 162.6 | 86.0 / 86.2 |
| `Data/Nat/Properties`, `Function/Bundles`, `Algebra/Bundles` | 3,261.5 / 3,205.3 | −1.7% | 217.3 / 212.8 | 99.8 / 100.0 |
| `Algebra/Lattice/Properties/BooleanAlgebra.agda` | 1,410.1 / 1,378.3 | −2.3% | — | 54.0 / 54.2 |
| `Data/List/Properties.agda` | 4,028.9 / 3,954.9 | −1.8% | — | 118.8 / 119.1 |
| agda-categories `Categories/2-Category.agda` | 5,217.8 / 5,033.2 | −3.5% | 291.9 / 283.4 | 120.2 / 120.5 |

Every workload produced the same stdout, diagnostics, and exit status with
both builds. The agda-categories module exits 1 with the same diagnostic
in both. All 1,187 standard-library modules, checked one per process, gave
identical output and exit status: 792 exit 0 and 395 exit 1. The
feature-case parity suite passes unchanged.

[Instruction samples](instructions.csv) · [Task-clock samples](task_clock.csv)
