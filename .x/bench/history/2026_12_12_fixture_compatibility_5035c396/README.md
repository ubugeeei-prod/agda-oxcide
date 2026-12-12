# Pinned Agda fixture compatibility at 5035c396

The [five-fixture run](all/results.json) on Darwin arm64 used the development
checker at `5035c396e361a89162a7b6f3f4956d7b2d2f809b` with eight jobs,
a 30-second deadline per file and 65,536 bytes per output stream. The
collector returned a nonzero status for 138 incomplete checks. There
were no internal, I/O, process or output-limit failures.

| Fixture | Accepted | Rejected | Timed out | Resource limit |
| --- | ---: | ---: | ---: | ---: |
| [Standard library](all/standard_library.json) | 1,084 | 103 | 0 | 0 |
| [Cubical](all/cubical.json) | 105 | 986 | 0 | 0 |
| [agda-categories](all/agda_categories.json) | 430 | 15 | 57 | 0 |
| [agda2hs](all/agda2hs.json) | 17 | 5 | 0 | 81 |
| [Agda primitive modules](all/agda.json) | 10 | 26 | 0 | 0 |
| **Total** | **1,646** | **1,135** | **57** | **81** |

Only agda-categories verdicts changed from the
[previous collection](../2026_12_12_fixture_compatibility_8a1857c4/README.md).
Nine former timeouts passed, two reached ordinary rejections and two
former acceptances timed out. The earlier ten-job run overlapped other
work. This difference in completed checks cannot establish a semantic
improvement. Every agda2hs resource failure reported an out-of-range
literal.

Rerun the two previously accepted modules in parallel with the same
executable, arguments and include roots without the collector deadline.
[Both completed successfully](categories_retry.txt). The timed run still
counts both as incomplete.

The separate six-job standard library check produced identical output.
The five roots that stopped at line 99 in Data.Rational.Properties now
reach line 258 after the [hidden witness change](../../../decisions/0760_checked_hidden_witness.md).
The Cubical output is byte-identical to the
[previous rerun](../2026_12_12_fixture_reruns/cubical/cubical.json).
