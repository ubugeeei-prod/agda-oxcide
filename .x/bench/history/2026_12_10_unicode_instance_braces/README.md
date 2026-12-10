# Unicode instance delimiter benchmark

The base is `629336f` and the candidate is `07bdfd2`. Both use the
development profile and pinned OxCaml 5.4.0+ox on an Apple M5 Pro,
Darwin 25.4.0 arm64. The generated 128-definition fixture is identical.

| Workload | Base CPU ns/operation | Candidate CPU ns/operation | Heap bytes/operation |
| --- | ---: | ---: | ---: |
| Scan | 91,989 | 107,288 | 277,864.2 |
| Parse | 162,945 | 171,645 | 216,200.3 |
| Full check | 950,750 | 808,602 | 2,203,512.6 |

Entries are medians of eight batches with alternating order. Run
`bench-agda WORKLOAD --iterations N --runs 2 --warmup 1`, where `N` is
512 for `agda_lex`, 256 for `agda_parse`, and 128 for `agda_check`.
Allocation and checksums agree for each workload. CPU varied substantially
between pairs on the shared development host.

The follow-up ran six paired invocations of
`bench-agda agda_lex --iterations 1024 --runs 1 --warmup 0`
with macOS `time -lp`. Median instructions retired moved from 1,636,700,633
to 1,635,691,535 (−0.06%). Median cycles moved from 358,605,037 to
364,051,358 (+1.5%). The scan's retired instruction count and heap allocation
were effectively unchanged on this fixture.

[Paired stage samples](stages.csv) · [Retired instruction samples](instructions.csv)
