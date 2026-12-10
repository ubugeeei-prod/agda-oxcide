# Do-statement lowering benchmark

The base is `b86f314` and the candidate is `3aabc7e`. Both use the
repository's dev profile and pinned OxCaml 5.4.0+ox on an Apple M5 Pro,
Darwin 25.4.0 arm64. These workloads check the existing 128-declaration
generated module without do notation.

Run the development benchmark executable with
`bench-agda WORKLOAD --iterations 32 --runs 5 --warmup 2`.
Each of the three workloads ran as separate base and candidate processes,
with one pair in each order. Every sample produced checksum 4096.

| Workload | Base CPU ns/operation | Candidate CPU ns/operation | Base heap bytes/operation | Candidate heap bytes/operation |
| --- | ---: | ---: | ---: | ---: |
| Parse | 246,500 | 249,469 | 225,690.5 | 225,690.5 |
| Typing | 580,953 | 570,469 | 1,954,242.5 | 1,954,242.5 |
| Full check | 1,004,125 | 1,020,406 | 2,457,794.5 | 2,457,794.5 |

Entries are medians of ten batches. CPU changes range from -1.8% to +1.6%
on a host running other development tasks. The allocation measurements
agree across the base and candidate for all three workloads.

[Raw paired batches](samples.csv)
