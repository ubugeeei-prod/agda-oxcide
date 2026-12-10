# Returned constructor head checks

Compare `226cd47636b9363806385f04afc0f3b394df0bda` with the version
that recognises saturated returned constructor arguments. Both
binaries use OxCaml 5.4.0+ox and the native benchmark flags on an
Apple M5 Pro running Darwin 25.4.0.

Seven pairs per workload alternate revision order. Each process runs
two warmup batches and one measured batch. Checksums and allocated bytes
agree across the [raw samples](samples.csv).

| Workload | Iterations per batch | Median wall time before / after | Median CPU time before / after | Bytes per operation before / after |
| --- | ---: | ---: | ---: | ---: |
| `agda_typing` | 128 | 50.75 / 48.90 ms | 44.80 / 45.13 ms | 1,705,640.63 / 1,705,640.63 |
| `agda_check` | 128 | 110.92 / 104.14 ms | 94.80 / 93.48 ms | 2,194,856.63 / 2,194,856.63 |
| `agda_implicit_32` | 256 | 15.72 / 16.08 ms | 13.50 / 13.48 ms | 228,184.44 / 228,184.44 |
