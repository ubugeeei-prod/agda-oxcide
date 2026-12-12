# Native test coverage at 2eac6610

The release-profile coverage mirror instrumented 109 implementations under
`lib/` and `agda-oxcide/` and ran the full `@runtest` alias with all five
fixture revisions pinned. The report has zero skipped instrumentation
points. This run used Apple M2 Max arm64, pinned OxCaml 5.4.0+ox, and Agda
2.8.0. The previous full run used Linux x86-64.

| Revision | Lines reached | Decision outcomes reached |
| --- | ---: | ---: |
| [`42bd6091`](../2026_12_12_branch_coverage_42bd6091/README.md) | 31,265 / 32,531 (96.11%) | 15,501 / 17,122 (90.53%) |
| `2eac6610f4416eb89b368688ab8004a57a07b33a` | 32,699 / 33,899 (96.46%) | 16,151 / 17,722 (91.14%) |

[Full report](coverage.json)

In the two text libraries, the focused tests reached every instrumented
line and outcome after the construction change.

| Revision | Lines reached | Decision outcomes reached |
| --- | ---: | ---: |
| `e3b861c6` | 189 / 189 | 150 / 151 |
| `001eb535` | 217 / 217 | 166 / 166 |

The focused command was
`./x cover --missed --tests lib/text_index --tests lib/text_scan lib/text_index lib/text_scan`.
The previous uncovered outcome was a negative checkpoint predecessor.
The colocated model establishes a positive search result for the first
line and a nondecreasing lower bound for the later lines.

The largest remaining outcome counts are in `unify.ml` (98), `termination.ml`
(94), `sizes.ml` (73), `expression.ml` (69), and `clauses.ml` (61).
