# Native test coverage at 9b6469ec

An instrumented release build ran the full `@runtest` alias with the
five pinned fixtures on Apple M2 Max arm64, with the project's OxCaml
compiler and Agda 2.8.0. The report covers 109 implementations under
`lib/` and `agda-oxcide/` with zero skipped instrumentation points.

| Revision | Lines reached | Decision outcomes reached |
| --- | ---: | ---: |
| [`2eac6610`](../2026_12_12_branch_coverage_2eac6610/README.md) | 32,699 / 33,899 (96.46%) | 16,151 / 17,722 (91.14%) |
| `9b6469ecea1453b804116a785770e9cc9cff8a29` | 32,800 / 34,002 (96.46%) | 16,202 / 17,779 (91.13%) |

The suite reached 101 additional lines and 51 additional outcomes. The
new implementation added 103 instrumented lines and 57 outcomes. Within
`rewriting.ml`, reached outcomes rose from 140 of 180 to 175 of 222.
The constructor tests cover ordinary reduction, built-in numeric heads,
datatype parameter validation, and the work limit for a cyclic rule.

[Full report](coverage.json) ·
[Native CI and safe Agda proofs](https://github.com/ubugeeei-prod/agda-oxcide/actions/runs/48929994351)
