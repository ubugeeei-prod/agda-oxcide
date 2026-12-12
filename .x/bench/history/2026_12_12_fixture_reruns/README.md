# Follow-up checks on the pinned libraries

All comparisons use the same pinned paths as the [five-fixture run](../2026_12_12_fixture_compatibility_8a1857c4/README.md).
The individual reruns below keep that run's deadline and capture limits.
They used the development checker on Darwin arm64.

| Checker | Jobs | Fixture | Accepted | Rejected | Incomplete |
| --- | ---: | --- | ---: | ---: | ---: |
| [26131a7d](standard_library/results.json) | 6 | [Standard library](standard_library/standard_library.json) | 1,084 | 103 | 0 |
| [28b77d01](cubical/results.json) | 7 | [Cubical](cubical/cubical.json) | 105 | 986 | 0 |
| [931f3514](standard_library_931f3514/results.json) | 5 | [Standard library](standard_library_931f3514/standard_library.json) | 1,084 | 103 | 0 |
| [b6fbbcdd](cubical/results_b6fbbcdd.json) | 6 | [Cubical](cubical/cubical.json) | 105 | 986 | 0 |

Every file retained its previous verdict. In particular,
Data.List.Relation.Binary.Sublist.DecPropositional checks after the
[empty pattern fix](../../../decisions/0748_empty_linear_index_patterns.md).
The final pair used byte-identical checker executables. The only
standard library output changes were the five roots importing or
defining Data.Rational.Properties. They now stop at line 99, after
[checking constructor injectivity](../../../decisions/0757_constructor_witnesses.md)
at line 93. In Cubical, 690 roots still stop at Equiv.Properties line
195. Both Cubical runs produced byte-identical outcome files.

## Follow-up on agda-categories timeouts

Select the 18 files accepted at fd308c15 that exceeded the 30-second
deadline at 8a1857c4. Run the same 8a1857c4 executable once per file,
two processes at a time, without the collector's deadline. Keep the same
include roots and checker budget. [All 18 checked](categories_retry.txt).
The timed run still counts these as incomplete. This retry covers only
that subset of the 66 timeouts.
