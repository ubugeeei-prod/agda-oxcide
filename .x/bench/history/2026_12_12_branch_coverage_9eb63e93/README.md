# Native test coverage at 9eb63e93

The instrumented release build ran the full `@runtest` alias with all five
fixtures pinned on Apple M2 Max arm64, using the pinned OxCaml compiler
and Agda 2.8.0. The report covers 109 implementations and has zero skipped
instrumentation points.

| Revision | Lines reached | Decision outcomes reached |
| --- | ---: | ---: |
| [`9b6469ec`](../2026_12_12_branch_coverage_9b6469ec/README.md) | 32,800 / 34,002 (96.46%) | 16,202 / 17,779 (91.13%) |
| `d6909bb5` | 32,812 / 34,015 (96.47%) | 16,209 / 17,785 (91.14%) |
| `9eb63e93905ecf9e1d630c38b55a93035c0d4943` | 32,816 / 34,015 (96.48%) | 16,218 / 17,785 (91.19%) |

The final nine decision outcomes came from the message-boundary tests.
The language server reached 123 of 131 outcomes, up from 117. JSON-RPC
reached 89 of 90 outcomes, up from 86, and all 122 lines.

[Full report](coverage.json) ·
[Native CI and safe Agda proofs](https://github.com/ubugeeei-prod/agda-oxcide/actions/runs/48930449727)
