# Release-profile effect of the third checker performance round

This comparison uses release builds of `agda-oxcide/bin/agx.exe` at
`ad98617`, and of the same tree with the production code of the round's
seven changes reverted. The seven changes are:

- `8ce6f55`: [variable operands](../2026_12_11_variable_operands/README.md)
- `2d6544c`: [structural parameters on demand](../2026_12_11_lazy_structural_parameters/README.md)
- `6424393`: [name order](../2026_12_11_name_order/README.md)
- `5cd4922` and `2c018d3`: [large-heap space overhead](../2026_12_11_large_heap_space_overhead/README.md)
- `c060c32`: [curried last binder](../2026_12_11_curried_last_binder/README.md)
- `1b65699`: [option flags](../2026_12_11_option_flags/README.md)

Later commits by other lanes had changed the termination checker, so the
on-demand structural parameters were reverted by hand. The reverted build
computes every function's structural parameters before the walk, as
`ddf96787` did.

Both builds use the pinned OxCaml `5.4.0-ox9` on a dedicated Blacksmith
testbox (`blacksmith-32vcpu-ubuntu-2404`, AMD EPYC, Linux 6.6). Instruction
counts come from Valgrind 3.27.1 `cachegrind --cache-sim=no`. CPU time is
the median `perf stat -e task-clock` over alternating runs, and peak RSS
comes from GNU `time`. Each observation runs `agx check --diagnostics compact
--color never` with the standard-library include, and the agda-categories
include for that workload. The 12 roots are those of the
[session comparison](../2026_12_11_session_performance_dd5fbe1/README.md).

| Workload | Jobs | Instructions M, before / after | Task clock ms, before / after | Peak RSS MiB, before / after |
| --- | ---: | ---: | ---: | ---: |
| `Data/Nat/Properties.agda` | 1 | 2,522.2 / 2,390.0 (−5.2%) | 171.9 / 166.5 (−3.2%) | 88.0 / 87.5 |
| `Data/Nat/Properties`, `Function/Bundles`, `Algebra/Bundles` | 1 | 3,447.2 / 3,267.1 (−5.2%) | 229.3 / 222.8 (−2.8%) | 99.2 / 102.0 |
| The same three modules | 4 | — | 273.9 / 266.3 (−2.8%) | 116.2 / 119.9 |
| `Algebra/Lattice/Properties/BooleanAlgebra.agda` | 1 | 1,496.8 / 1,396.8 (−6.7%) | — | 55.8 / 55.8 |
| `Data/List/Properties.agda` | 1 | 4,276.3 / 4,046.2 (−5.4%) | — | 120.6 / 120.9 |
| agda-categories `Categories/2-Category.agda` | 1 | 13,477.2 / 12,868.8 (−4.5%) | — | — |
| 12 standard-library roots | 1 | 30,866.1 / 30,526.6 (−1.1%) | 1,997.9 / 2,020.3 (+1.1%) | 251.7 / 201.2 (−20.1%) |
| The same 12 roots | 4 | — | 2,765.4 / 2,802.0 (+1.3%) | 657.6 / 510.8 (−22.3%) |

Task clock medians come from 9 runs per build for the single modules and the
serial batch, 7 for the parallel batch, and 5 for the 12 roots. Valgrind gives
no instruction count for `--jobs 4`. The 12-root batches trade the 5%
saved elsewhere for lower peak memory: after the major heap passes 8 Mi
words, they collect with the smaller space overhead.

The agda-categories module checks further than at the start of the round,
because of other lanes' work. Both builds now stop at
`Categories/Category/Monoidal/Instance/StrictCats.agda:49:11` with the same
diagnostic, so its row does not compare with earlier entries.

Every workload gave the same stdout, diagnostics, and exit status with both
builds. All 1,187 standard-library modules, one per process, gave identical
output and exit status: 874 exit 0 and 313 exit 1.

## Language server

`./x bench-lsp` ran four times on the same testbox, alternating between the
current tree and the reverted one. Each run takes 50 measured exchanges per
workload after 5 warmups. Run medians, in µs:

| Workload | Current tree | Reverted |
| --- | ---: | ---: |
| `stdio_4k` | 8.7, 11.5 | 8.9, 8.8 |
| `stdio_256k` | 189.9, 174.5 | 152.7, 175.2 |
| `edit_full_256k` | 180.7, 201.7 | 220.7, 184.8 |
| `edit_range_256k` | 54.5, 45.6 | 52.1, 52.4 |
| `outline_512` | 418.1, 414.8 | 419.8, 461.9 |
| `imports_disk` | 80.3, 81.4 | 77.1, 86.2 |
| `imports_overlay` | 52.2, 66.6 | 52.3, 68.0 |

Runs of the same tree vary as much as the two trees differ, so the round
shows no measurable effect on the editor path. The server keeps the
runtime's default space overhead.

[Instruction samples](instructions.csv) · [Task-clock samples](task_clock.csv) ·
[Language-server samples](lsp.csv)
