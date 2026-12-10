# Finally stuck argument pruning

Compare `61ef387c807929aff89640c80f4f0a2dd1ff10c4` with the version
that prunes unused arguments of finally stuck applications. Both
binaries use OxCaml 5.4.0+ox and the native benchmark flags on an
Apple M5 Pro running Darwin 25.4.0.

Seven pairs per workload alternate revision order. Each process runs
two warmup batches and one measured batch. Checksums and allocated bytes
agree across the [raw samples](samples.csv).

| Workload | Iterations per batch | Median wall time before / after | Median CPU time before / after | Bytes per operation before / after |
| --- | ---: | ---: | ---: | ---: |
| `agda_typing` | 128 | 77.86 / 75.00 ms | 67.22 / 70.40 ms | 1,705,640.63 / 1,705,640.63 |
| `agda_check` | 128 | 134.35 / 125.46 ms | 116.54 / 117.09 ms | 2,194,856.63 / 2,194,856.63 |
| `agda_implicit_32` | 256 | 16.50 / 16.30 ms | 16.28 / 15.75 ms | 228,184.44 / 228,184.44 |

Typing alone has a higher median CPU time in this run. Full-check
CPU time is within 0.5%. The wall and CPU medians move in different
directions for the first two workloads.
