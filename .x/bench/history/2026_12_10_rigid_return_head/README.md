# Rigid returned argument checks

Compare the native benchmark built from `b86f314be37bbd228e780130f0860d6fb28bdcb9`
with the version that compares blocked applications when their possible
reductions return a rigid argument. Both binaries used OxCaml 5.4.0+ox and the
repository's development profile with the native benchmark flags on an Apple
M5 Pro running Darwin 25.4.0.

The [raw samples](samples.csv) contain nine paired runs per workload. Each
binary runs in a fresh process with two warmup batches and one measured batch.
Execution order alternates within pairs. The checksums agree across all runs.

| Workload | Iterations per batch | Median wall time before / after | Median CPU time before / after | Bytes per operation before / after |
| --- | ---: | ---: | ---: | ---: |
| `agda_typing` | 96 | 59.57 / 62.00 ms | 56.03 / 57.41 ms | 1,954,240.83 / 1,954,240.83 |
| `agda_check` | 96 | 112.00 / 123.49 ms | 98.19 / 100.04 ms | 2,457,792.83 / 2,457,792.83 |
| `agda_implicit_32` | 256 | 25.73 / 23.11 ms | 20.68 / 20.51 ms | 232,544.44 / 232,544.44 |

Allocation counts are identical. The typing and full check medians are slower
on this shared host, and the implicit workload medians are faster. Timing
varies across pairs. These runs do not resolve whether the timing differences
will reproduce on a dedicated runner.
