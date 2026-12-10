# Neutral argument pruning checks

Compare the native benchmark built from `1ab1e8621790a95a06f2aa1818478392b0448d6a`
with the version that prunes unused arguments beside rigid variable
applications. Both binaries used OxCaml 5.4.0+ox and the repository's
development profile with the native benchmark flags on an Apple M5 Pro
running Darwin 25.4.0.

The [raw samples](samples.csv) contain nine pairs per workload. Each binary
runs in a fresh process with two warmup batches and one measured batch.
Execution order alternates within pairs. All checksums agree.

| Workload | Iterations per batch | Median wall time before / after | Median CPU time before / after | Bytes per operation before / after |
| --- | ---: | ---: | ---: | ---: |
| `agda_typing` | 192 | 150.81 / 151.59 ms | 117.80 / 116.61 ms | 1,954,240.42 / 1,954,240.42 |
| `agda_check` | 192 | 282.42 / 320.41 ms | 206.71 / 207.22 ms | 2,457,792.42 / 2,457,792.42 |
| `agda_implicit_32` | 512 | 50.00 / 44.45 ms | 38.65 / 39.14 ms | 232,544.22 / 232,544.22 |

Allocation counts match exactly and median CPU time changes by less than
1.3% in these runs. Wall time varies with workload on the shared host.
The full check's median wall time increases by 13.5%. A dedicated runner can
measure how much of that difference persists.
