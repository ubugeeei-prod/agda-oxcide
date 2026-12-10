# Datatype scope pruning checks

Compare the native benchmark built from `e39a1051ae1211039c08ad1893384f3605a57f76`
with the version that restricts direct metavariable arguments of rigid
datatypes. Both binaries used OxCaml 5.4.0+ox and the repository's native
benchmark flags on an Apple M5 Pro running Darwin 25.4.0.

The [raw samples](samples.csv) contain seven pairs per workload. Each
process runs two warmup batches and one measured batch, with the order
alternating across pairs. All checksums agree.

| Workload | Iterations per batch | Median wall time before / after | Median CPU time before / after | Bytes per operation before / after |
| --- | ---: | ---: | ---: | ---: |
| `agda_typing` | 128 | 97.24 / 104.94 ms | 75.59 / 74.24 ms | 1,709,448.63 / 1,709,448.63 |
| `agda_check` | 128 | 203.97 / 212.39 ms | 131.84 / 131.52 ms | 2,201,448.63 / 2,201,448.63 |
| `agda_implicit_32` | 256 | 29.34 / 26.23 ms | 19.91 / 19.63 ms | 227,696.44 / 227,696.44 |

Allocation counts match exactly. Median CPU times differ by less than 2%.
The full check's median wall time increases by 4.1% on the shared host.
