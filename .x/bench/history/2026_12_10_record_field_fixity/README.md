# Record field fixity checks

Compare `9487396b390973479bf2e4aea20104fa2e6354c0` with the version
that retains local field fixity. Both binaries use OxCaml 5.4.0+ox
and the native benchmark flags on an Apple M5 Pro running Darwin 25.4.0.

Seven pairs per workload alternate revision order. Each process runs
two warmup batches and one measured batch. Checksums agree across the
[raw samples](samples.csv).

| Workload | Iterations per batch | Median wall time before / after | Median CPU time before / after | Bytes per operation before / after |
| --- | ---: | ---: | ---: | ---: |
| `agda_parse` | 256 | 41.11 / 43.36 ms | 39.99 / 42.20 ms | 216,200.31 / 216,200.31 |
| `agda_typing` | 128 | 43.04 / 45.58 ms | 42.67 / 44.96 ms | 1,705,640.63 / 1,705,664.63 |
| `agda_check` | 128 | 122.45 / 117.54 ms | 114.93 / 114.67 ms | 2,194,856.63 / 2,194,880.63 |

The initial implementation factored a predicate out of both lookup
paths and allocated 8,216 extra bytes per typing and check operation.
The final version restores the ordinary predicate and measures 24
extra bytes per operation. [Initial trial samples](factored_samples.csv)

The CLI control checks 128 records, each with a right-associative
binary field and a law with both compositions parenthesized. Both
binaries check 512 definitions. Seven measured process pairs after
one discarded warmup pair show median wall time 16.85 / 18.31 ms
and median peak RSS 14,188,544 / 14,450,688 bytes.
[Record control samples](records_samples.csv)
