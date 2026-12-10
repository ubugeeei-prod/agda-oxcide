# Typed unit record eta benchmark

The base is `6571e2c` and the candidate is `f303bff`. Both use
the development profile and pinned OxCaml 5.4.0+ox on an Apple M5 Pro,
Darwin 25.4.0 arm64. The generated 128-definition fixture is identical
and does not rely on the unit-record eta rule.

| Workload | Base CPU ns/operation | Candidate CPU ns/operation | Heap bytes/operation |
| --- | ---: | ---: | ---: |
| Typing | 330,143 | 342,422 | 1,706,664.3 |
| Full check | 608,537 | 603,264 | 2,200,728.3 |

Numbers are medians of eight batches. Run the native benchmark with
`bench-agda WORKLOAD --iterations 256 --runs 2 --warmup 1` for
`agda_typing` and `agda_check`; each binary runs first in two pairs.
Every sample produced checksum 32768. Heap bytes agree for both
workloads. Median CPU increased by 3.7% for typing and decreased by
0.9% for full checking on the shared development host.

[Raw paired batches](samples.csv)
