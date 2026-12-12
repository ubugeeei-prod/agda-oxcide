# Standard library and Cubical at 8a1857c4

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
