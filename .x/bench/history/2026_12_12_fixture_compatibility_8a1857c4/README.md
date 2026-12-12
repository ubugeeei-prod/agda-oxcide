# Pinned Agda fixture compatibility at 8a1857c4

The [five-fixture run](all/results.json) checked all 2,919 modules with the
development executable at `8a1857c446f0499aae7884030bc9603f70db1307`.
It accepted 1,639 and rejected 1,133. The remaining 147 checks were
incomplete, so the collector exited unsuccessfully. There were no internal,
I/O, process or output-limit failures.

| Fixture | Accepted | Rejected | Timed out | Resource limit |
| --- | ---: | ---: | ---: | ---: |
| [Standard library](all/standard_library.json) | 1,084 | 103 | 0 | 0 |
| [Cubical](all/cubical.json) | 105 | 986 | 0 | 0 |
| [agda-categories](all/agda_categories.json) | 423 | 13 | 66 | 0 |
| [agda2hs](all/agda2hs.json) | 17 | 5 | 0 | 81 |
| [Agda primitive modules](all/agda.json) | 10 | 26 | 0 | 0 |

Compared by pinned path with [fd308c15](../2026_12_12_fixture_compatibility_fd308c15/README.md),
119 rejections and one timeout became acceptances. No acceptance became a
rejection. Eighteen previously accepted agda-categories modules hit the
30-second deadline. All 81 agda2hs resource failures reported literals
outside the supported range, including seven former rejections.

The Apple M2 Max run used Darwin arm64, ten jobs and a 65,536-byte limit
per stream. Other builds and corpus checks ran concurrently. The previous
run used 20 jobs on Linux x86-64, so the elapsed deadlines are sensitive
to the different hosts and loads.

## Separate standard library and Cubical checks

The two collectors ran concurrently on Darwin arm64 with the same
development executable, a 30-second deadline for each file and a
65,536-byte limit per stream. Both reports record the executable and
manifest digests. Neither run recorded incomplete checks or internal errors.

| Corpus | Jobs | Accepted | Rejected | Evidence |
| --- | ---: | ---: | ---: | --- |
| Standard library | 8 | 1,084 | 103 | [Inputs](standard_library/results.json) · [Outcomes](standard_library/standard_library.json) |
| Cubical | 4 | 105 | 986 | [Inputs](cubical/results.json) · [Outcomes](cubical/cubical.json) |

Every acceptance from [4031c7c8](../2026_12_12_fixture_compatibility_4031c7c8/README.md)
remains. The [equality primitives](../../../decisions/0730_data_equality_erasure.md)
let five more standard library modules check. All Cubical verdicts are
unchanged. The [square endpoint disagreement](../../../decisions/0705_square_endpoint_oracle.md)
still affects 690 roots.
