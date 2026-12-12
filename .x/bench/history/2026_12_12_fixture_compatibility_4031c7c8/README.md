# Standard library and Cubical at 4031c7c8

Two concurrent collectors used the same development executable on
Darwin arm64. The executable and fixture manifest digests match in
both reports. Each file had a 30-second deadline and a 65,536-byte
limit per stream. Compare verdicts only across these runs.

| Fixture | Jobs | Accepted | Rejected | Incomplete | Evidence |
| --- | ---: | ---: | ---: | ---: | --- |
| Standard library | 8 | 1,079 | 108 | 0 | [Inputs](standard_library/results.json) · [Outcomes](standard_library/standard_library.json) |
| Cubical | 4 | 105 | 986 | 0 | [Inputs](cubical/results.json) · [Outcomes](cubical/cubical.json) |

Compared by file with the [previous collection](../2026_12_12_rewrite_proofs_and_imports/README.md#postponed-projection-families),
25 more Cubical modules check and every previous acceptance remains.
No standard library verdict changed. Neither run reported an internal
error. 690 Cubical roots stop at the same
[square endpoint disagreement](../../../decisions/0705_square_endpoint_oracle.md).
