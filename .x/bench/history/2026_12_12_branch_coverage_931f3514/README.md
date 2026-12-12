# Native test coverage at 931f3514

On Darwin arm64, `./x cover` instrumented 113 implementations under
`lib/` and `agda-oxcide/` and ran the full `@runtest` alias with the
five pinned fixtures. No instrumentation points were skipped.

| Revision | Lines reached | Branch outcomes reached |
| --- | ---: | ---: |
| [28b77d01](../2026_12_12_branch_coverage_28b77d01/README.md) | 34,918 / 36,201 (96.46%) | 17,395 / 19,128 (90.94%) |
| [931f351487de36783ef853af44a0b45b7d0240f2](coverage.json) | 34,991 / 36,262 (96.49%) | 17,437 / 19,158 (91.02%) |

The tests reached 73 more lines and 42 more branch outcomes. Missed
lines fell from 1,283 to 1,271 and missed outcomes from 1,733 to 1,721.
The implementation and test suite both changed.

[CI at this revision](https://github.com/ubugeeei-prod/agda-oxcide/actions/runs/48959878355)
reported 4,130 named tests. All 135 audited modules have tests and safe
Agda specifications. The source hashes in the arm64 verification report
matched this checkout.

## Index splitting

Run the adjacent tests with one change enabled at a time.

```
./x mutate agda-oxcide/semantics/elab/indices.ml agda-oxcide/semantics/elab/indices_test.ml
```

| Implementation | Detected | Survived | Timed out | Excluded |
| --- | ---: | ---: | ---: | ---: |
| [Before test additions](../../../decisions/0752_index_mutation_controls.md) | 149 / 236 | 87 | 0 | 0 |
| [Same implementation with new tests](../../../decisions/0752_index_mutation_controls.md) | 159 / 236 | 77 | 0 | 0 |
| [Cross-projection refinement](../../../decisions/0758_cross_projection_indices.md) | 173 / 252 | 79 | 0 | 0 |
| [Constructor witnesses](index_mutations.txt) | 172 / 255 | 83 | 0 | 0 |

Only the first two rows isolate a test change. Both the implementation
and the set of mutations changed in each subsequent row. The final row
links to the full list of surviving changes. A surviving change can also
be equivalent for well-typed inputs. These numbers describe one module.
