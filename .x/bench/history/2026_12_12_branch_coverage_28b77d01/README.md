# Native test coverage at 28b77d01

On Darwin arm64, the coverage runner instrumented 113 implementations
under `lib/` and `agda-oxcide/` and ran the complete `@runtest` alias
with the five pinned fixtures. No instrumentation points were skipped.

| Revision | Lines reached | Branch outcomes reached |
| --- | ---: | ---: |
| [8a1857c4](../2026_12_12_branch_coverage_8a1857c4/README.md) | 34,775 / 36,128 (96.25%) | 17,277 / 19,067 (90.61%) |
| [28b77d01989a1c2acb628aa4a495d516a2502f44](coverage.json) | 34,918 / 36,201 (96.46%) | 17,395 / 19,128 (90.94%) |

The suite reached 143 additional lines and 118 additional branch outcomes.
Missed lines fell from 1,353 to 1,283 and missed outcomes from 1,790 to
1,733. Both the tests and measured implementations changed.

[CI at this revision](https://github.com/ubugeeei-prod/agda-oxcide/actions/runs/48957826729)
reported 4,047 named tests and 134 colocated safe specifications.
The [index mutation experiment](../../../decisions/0749_health_record_emptiness.md)
measures the detection of individual changes in one implementation.
