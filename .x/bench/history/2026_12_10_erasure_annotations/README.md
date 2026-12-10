# Erasure annotation benchmark

The base is `e39a105` and the candidate is `1f038aa`. Both use
the development profile and pinned OxCaml 5.4.0+ox on an Apple M5 Pro,
Darwin 25.4.0 arm64. The existing generated fixture has 128 definitions
and contains no erasure annotations.

| Workload | Base CPU ns/operation | Candidate CPU ns/operation | Base heap bytes/operation | Candidate heap bytes/operation |
| --- | ---: | ---: | ---: | ---: |
| Parse | 217,305 | 223,756 | 214,136.3 | 216,200.3 |
| Full check | 992,105 | 1,000,449 | 2,201,448.6 | 2,203,512.6 |

Each row is a median of eight batches from four process pairs, alternating
order. Run the native benchmark with
`bench-agda agda_parse --iterations 256 --runs 2 --warmup 1`
or `bench-agda agda_check --iterations 128 --runs 2 --warmup 1`.
Checksums were 32768 and 16384, respectively, across all samples.

Median CPU increased by 3.0% for parsing and 0.8% for full checking on the
shared development host. Both workloads allocated 2064 additional bytes
per operation. The concrete tree carries a quantity field on each
signature and named binder.

[Raw paired batches](samples.csv)
