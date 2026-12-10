# Benchmark library extraction

Compare `29bedb4` with `fc2419b` using the pinned OxCaml release build on
Apple Silicon macOS. Run the same entrypoints in both checkouts.

```sh
./x bench --iterations 8193 --warmup 1 --runs 7
./x bench-agda --iterations 17 --warmup 1 --runs 7
./x profile source_copy --iterations 64 --sampling-rate 1
```

The primitive and Agda CSVs contain 84 and 112 rows per revision. Every
value outside the wall and CPU time columns matches, including allocation,
checksum, and document-work counters. The profiles both report checksum 32
and 512 sampled words across two allocation sites. The stack frames show
where the extracted functions run. The comparison establishes measurement
parity for these workloads.

| Run | Before | After |
| --- | --- | --- |
| Primitives | [CSV](bench_before.csv) | [CSV](bench_after.csv) |
| Agda | [CSV](bench_agda_before.csv) | [CSV](bench_agda_after.csv) |
| Allocation profile | [Text](bench_profile_before.txt) | [Text](bench_profile_after.txt) |
