# Native test coverage at b6fbbcdd

The Darwin arm64 run of `./x cover` instrumented 113 implementations,
skipped no points and ran the complete `@runtest` alias with all five
pinned fixtures. The implementation sources were unchanged.

| Revision | Lines reached | Branch outcomes reached |
| --- | ---: | ---: |
| [931f3514](../2026_12_12_branch_coverage_931f3514/README.md) | 34,991 / 36,262 (96.49%) | 17,437 / 19,158 (91.02%) |
| [b6fbbcdd0e2effb74447674d64aea13a9242466d](coverage.json) | 34,991 / 36,262 (96.49%) | 17,436 / 19,158 (91.01%) |

Only `lib/snap/snap.ml` differs in the per-file counts, with 137 of
149 outcomes reached after 138 in the previous run. The reason for the
variation is open. The index suite exercises the same lines and outcomes
while now detecting two more changes in behavior.

[CI](https://github.com/ubugeeei-prod/agda-oxcide/actions/runs/48960295101)
reported 4,131 named tests and 135 tested modules with safe specifications.
The arm64 report's source hashes matched the measured checkout.

## Index splitting

The [field order case](../../../decisions/0759_irrelevant_field_positions.md)
distinguishes an ordinary payload from a forced index after skipping
irrelevant evidence. Compare the same 255 changes to `indices.ml`.

```
./x mutate agda-oxcide/semantics/elab/indices.ml agda-oxcide/semantics/elab/indices_test.ml
```

| Suite | Detected | Survived | Timed out | Excluded |
| --- | ---: | ---: | ---: | ---: |
| [41 cases](../2026_12_12_branch_coverage_931f3514/index_mutations.txt) | 172 | 83 | 0 | 0 |
| [42 cases](index_mutations.txt) | 174 | 81 | 0 | 0 |
