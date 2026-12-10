# Local type inference checks

Compare the native benchmark built from `8ac762f1922bc53ec160e1f82ef5d993aeabbe1c`
with the version that keeps where metavariables open through the enclosing
clause. Both binaries used OxCaml 5.4.0+ox and the repository's native
benchmark flags on an Apple M5 Pro running Darwin 25.4.0.

The [raw samples](samples.csv) contain seven pairs per workload. Each
process runs two warmup batches and one measured batch. Execution order
alternates across pairs. Checksums agree for all workloads.

| Workload | Iterations per batch | Median wall time before / after | Median CPU time before / after | Bytes per operation before / after |
| --- | ---: | ---: | ---: | ---: |
| `agda_typing` | 128 | 127.03 / 127.83 ms | 73.08 / 69.94 ms | 1,709,448.63 / 1,709,552.63 |
| `agda_check` | 128 | 145.08 / 180.91 ms | 121.10 / 119.20 ms | 2,201,448.63 / 2,201,552.63 |
| `agda_implicit_32` | 256 | 22.00 / 21.46 ms | 18.03 / 18.02 ms | 227,696.44 / 227,800.44 |

The first implementation passed the deferral boolean as a dynamic
optional argument. It allocated 2,152 extra bytes per operation on
`agda_typing` and `agda_check`. The strict zero-allocation selector brings
that increase to 104 bytes per operation on all three workloads.
[Optional argument trial samples](optional_samples.csv)

A separate CLI workload repeats the explicitly annotated `use-local`
shape from `definitions.agda` across 256 definitions. The generated
helper binder is `(value : Witness Nat)`, and the module imports natural
numbers directly. Both binaries check 515 definitions. Seven measured
process pairs with one discarded warmup pair show median wall time
24.19 ms before and 22.73 ms after. Median peak RSS is 15,122,432 bytes
before and 15,106,048 bytes after. [CLI samples](local_samples.csv)

On the shared host, the full-check median wall time increases by 24.7%
while median CPU time falls by 1.6%. The wall-time samples vary across
pairs. These results establish the allocation change and leave the
wall-time difference for dedicated-runner measurement.
