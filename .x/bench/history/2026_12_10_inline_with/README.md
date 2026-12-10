# Inline with parsing and checking

Compare the native benchmark built from `6571e2c5baa9ab266b54b2362fae0c104e9fc917`
with the version that checks simultaneous inline with patterns. Both use
OxCaml 5.4.0+ox and the native benchmark flags on an Apple M5 Pro running
Darwin 25.4.0.

The [raw native samples](samples.csv) pair seven runs per workload.
Each process runs two warmup batches and one measured batch, alternating
revision order across pairs. The workload checksums agree.

| Workload | Iterations per batch | Median wall time before / after | Median CPU time before / after | Bytes per operation before / after |
| --- | ---: | ---: | ---: | ---: |
| `agda_parse` | 512 | 79.75 / 79.82 ms | 79.60 / 78.89 ms | 216,200.16 / 216,200.16 |
| `agda_check` | 128 | 75.82 / 74.85 ms | 75.70 / 74.79 ms | 2,200,728.63 / 2,200,728.63 |

A CLI control repeats 256 ordinary `Bool → Nat` with definitions.
Each definition matches a Boolean argument in separate ellipsis clauses.
Both revisions check 512 definitions. After one warmup pair, seven
measured process pairs give median wall time 10.27 / 10.58 ms and median
peak RSS 14,368,768 / 14,483,456 bytes. [CLI samples](ordinary_with_samples.csv)
