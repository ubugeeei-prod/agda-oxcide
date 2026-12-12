# Coverage and compatibility at 7753ec97

The Darwin arm64 instrumented test run covered 114 implementations
with zero skipped points. The [CI run](https://github.com/ubugeeei-prod/agda-oxide/actions/runs/48971276658)
reported 4,326 named cases and 138 modules with tests and safe Agda
specifications. The arm64 report's source hashes matched the instrumented
checkout before dashboard generation. Native refinement remains open.

| Revision | Lines reached | Branch outcomes reached |
| --- | ---: | ---: |
| [f584101b](../2026_12_12_branch_coverage_f584101b/README.md) | 35,510 / 36,811 (96.47%) | 17,829 / 19,588 (91.02%) |
| [7753ec9743e5fe64b62f7002e6ad64c846a870f3](coverage.json) | 35,717 / 37,026 (96.46%) | 17,958 / 19,734 (91.00%) |

Tests reached 207 more lines and 129 more branch outcomes. The code
grew by 215 lines and 146 outcomes, leaving 8 more missed lines and
17 more missed outcomes.

## Mutation testing

| Target and run | Detected | Survived | Excluded | Timed out |
| --- | ---: | ---: | ---: | ---: |
| [Lexer at dd052f76](lexer_before.txt) | 654 / 817 | 140 | 0 | 23 |
| [Lexer at 5056ebcc](lexer_mutations.txt) | 666 / 817 | 128 | 0 | 23 |
| [Nat128 at 7753ec97](nat128_mutations.txt) | 161 / 166 | 5 | 0 | 0 |
| [Index splitting at 7753ec97](index_mutations.txt) | 243 / 362 | 119 | 0 | 0 |

The [lexer tests](../../../decisions/0789_numeric_token_boundaries.md)
distinguish signed integers from exponents and probe radix and word
boundaries. Both lexer runs use the same implementation. The number
of candidate mutations in index splitting grew from 261 to 362 as
the implementation changed. The detection rate fell from 67.82% to
67.13%. Counts include every site. Timeouts remain separate.

## agda2hs

The [eight-worker run](agda2hs/results.json) used a 30-second deadline
per source. All [103 modules](agda2hs/agda2hs.json) completed.
The [per-file comparison](agda2hs/comparison.json) against
[f584101b](../2026_12_12_branch_coverage_f584101b/README.md) retained
all 46 accepted modules, gained 24 and kept 33 rejections. The first
14 additions followed [instance argument inference](../../../decisions/0784_instance_pattern_arguments.md)
and [local erased helpers](../../../decisions/0792_erased_instance_helpers.md). The remaining
10 followed [rewrite settlement](../../../decisions/0795_settle_rewrite_arguments.md).

Run Agda 2.8.0 once per path from the report, in report order. Each
column below used its own clean export of the pinned base and containers
sources. Both runs used `--no-libraries` and the includes and flags in
the [manifest](../../../fixtures/manifest.json). Only the second run
added `--double-check`. Each run reused its own interfaces. The
[observations](agda2hs/observations.tsv) retain both exit codes and
the first error code for the additional check.

| agx | Agda with manifest flags | Agda with additional check | Modules |
| --- | --- | --- | ---: |
| Accepted | Accepted | Accepted | 50 |
| Accepted | Accepted | Rejected | 20 |
| Rejected | Accepted | Accepted | 15 |
| Rejected | Accepted | Rejected | 18 |

The 38 additional-check failures first report unresolved metavariables
(21), stuck unification (11) or a hiding mismatch (6). Several originate
in shared imports. A repeated import failure counts once per affected
root. The 33 native rejections first reach Law.Eq.Def (10),
Law.Semigroup.Def (8), Law.Num.Def (5), Data.Map.Prop (4), Extra.Erase
(2) or one of four other modules. This focused run leaves the
[five-fixture aggregate](../2026_12_12_fixture_compatibility_5035c396/README.md)
at its original revision.
