# Option defaults without copying the option table

`Options.raw` read an option as its last assignment, or else as its default.
It computed the default first, with `List.find` over `switches @ specials`,
which copied the 61-entry switch table on every read and discarded the copy
whenever the flag had been assigned. Hot paths read options. Sized-type
subtyping reads `--sized-types` before each unification (`2411a31`), and a
fresh universe level reads `--universe-polymorphism` (`b8349d4`). Before the
change, a Memprof profile of `Data/Nat/Properties` attributed 9% of sampled
allocation to `Options.describe`. The combined table is now built once, and
the default is looked up only for an unassigned flag.

Release builds of `agda-oxcide/bin/agx.exe` at `2debe17` and with this
change ran on a dedicated Blacksmith testbox (`blacksmith-32vcpu-ubuntu-2404`,
pinned OxCaml `5.4.0-ox9`). Instructions come from Valgrind 3.26.0
`cachegrind --cache-sim=no`. Task clock is the median `perf stat -e task-clock`
of 9 alternating runs. Peak RSS comes from GNU `time`. The workloads are those
of the [regression bisect](../2026_12_12_regression_bisect/README.md).

| Workload | Instructions M, before / after | Change | Task clock ms, before / after | Peak RSS MiB, before / after |
| --- | ---: | ---: | ---: | ---: |
| `Data/Nat/Properties.agda` | 2,649.4 / 2,424.2 | −8.5% | 183.3 / 171.7 (−6.4%) | 89.8 / 89.0 |
| `Data/Nat/Properties`, `Function/Bundles`, `Algebra/Bundles` | 3,777.2 / 3,312.4 | −12.3% | 263.6 / 233.0 (−11.6%) | 116.8 / 105.0 |
| `Algebra/Lattice/Properties/BooleanAlgebra.agda` | 1,571.0 / 1,396.9 | −11.1% | — | 57.3 / 56.8 |
| `Data/List/Properties.agda` | 4,572.0 / 4,099.0 | −10.3% | — | 123.8 / 123.5 |

Every workload gave the same stdout, diagnostics, and exit status with both
builds. With this change and the
[module-application copy table](../2026_12_12_applied_copy_table/README.md),
all 1,187 standard-library modules, one per process, gave the same output and
exit status as `2debe17`: 916 exit 0 and 271 exit 1. The elaboration tests,
the formatting check, and the feature-case parity suite pass.

[Instruction samples](instructions.csv) · [Task-clock samples](task_clock.csv)
