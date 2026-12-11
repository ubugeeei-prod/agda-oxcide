# Reach ninety percent branch coverage

Expand the native suite with checked corpus examples and source fragments
that exercise distinct parser and diagnostic behavior. Run them through
the same `agx` commands used outside tests. A successful check asserts the
definition count. A rejected check asserts the diagnostic and status. HIR
checks identify relevant declarations and primitives. Lossless checks
reconstruct the complete source from the printed leaves, including when a
syntax diagnostic prevents a concrete tree.

Keep the corpus in its existing pinned checkouts. The test action uses
Dune's source root to read them and reruns because those directories are
outside Dune's scanned tree. The proof and fixture verification in
`./x check` continues to establish the provenance of those inputs.

Add focused checks for malformed declarations and escapes, builtin
registration, invalid solver proposals, resource limits, snapshot paths,
CLI diagnostics, and LSP session state. Keep the production code and
instrumentation policy as supplied by `main`.

| Full native coverage run | Instrumented implementations | Lines reached | Decision outcomes reached |
| --- | ---: | ---: | ---: |
| `2993f7a` | 94 | 16,862 / 18,312 (92.08%) | 8,140 / 9,607 (84.73%) |
| Suite changes on `acc4fcb` | 94 | 17,654 / 18,428 (95.80%) | 8,749 / 9,694 (90.25%) |

`./x cover` completed the full test suite with zero skipped counter points.
The source tree changed between the two runs, so their denominators differ.
The final report is available in `.tools/coverage/coverage.json` and
`.tools/coverage/report.txt` after running the task.
