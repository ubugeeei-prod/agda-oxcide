# Native test coverage at 5035c396

On Darwin arm64, the instrumented run covered 113 implementations with
the five pinned fixtures and no skipped points. A previous copy of the
processor in the coverage mirror caused a duplicate Dune package error.
Moving that generated directory aside allowed the full `@runtest` run to
finish. The [mirror change](../../../decisions/0761_project_name.md#reusing-instrumented-builds-after-the-move)
gives subsequent runs their own directories.

| Revision | Lines reached | Branch outcomes reached |
| --- | ---: | ---: |
| [b6fbbcdd](../2026_12_12_branch_coverage_b6fbbcdd/README.md) | 34,991 / 36,262 (96.49%) | 17,436 / 19,158 (91.01%) |
| [5035c396e361a89162a7b6f3f4956d7b2d2f809b](coverage.json) | 35,004 / 36,274 (96.50%) | 17,449 / 19,172 (91.01%) |

The tests reached 13 more lines and 13 more branch outcomes. Missed
lines fell from 1,271 to 1,270 and missed outcomes rose from 1,722 to
1,723. Both the implementation and the tests changed.

[CI](https://github.com/ubugeeei-prod/agda-oxide/actions/runs/48961694990)
reported 4,132 named tests and 135 audited modules with tests and safe
specifications. The x64 verification report's source hashes matched
the measured checkout.

## Index splitting

```
./x mutate agda-oxide/semantics/elab/indices.ml agda-oxide/semantics/elab/indices_test.ml
```

The [42-case suite](index_mutations.txt) detected 174 of 255 changes
(68.24%). All 81 surviving changes match the previous run after adjusting
the processor path. There were no exclusions or timeouts. The mutation
run used the new mirror location on the same implementation and tests.
