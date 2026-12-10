# Put reusable development libraries in lib

Place reusable code in `lib/` when its inputs and behavior make sense
independently of the Agda processor and this repository. That includes low-level
primitives as well as testing, measurement, process, and mutation libraries.
Move each interface, test, and specification with the implementation it describes.

Keep `.x/` for the task entrypoint, agx workloads, verifier, worktree mutation
driver, fixture manifests, and recorded evidence. Commands continue to run
through `./x`, which supplies the repository-specific inputs to the libraries.

Classify the four development libraries by their source directories in the
dependency audit. Production libraries may use generic runtime packages.
Development packages may also use the reusable test and tool libraries.

The benchmark comparison preserved the workload, run count, checksum, allocated
bytes, and work counters in all 196 rows from `bench` and `bench-agda`. The
full-rate `source_copy` profile preserved checksum 32 and 512 sampled words.
Wall and CPU times vary between runs.
[Benchmark samples](../bench/history/2026_12_10_bench_extraction/README.md)
