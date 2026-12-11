# Snapshot dump rendering contracts

The branch coverage expansion on `e10ba73` reached rendering paths whose
output could change without failing a test. Record the exact output of
two small inputs at the dump functions' public boundaries.

- The HIR snapshot anchors at the first declaration of the checked input
  and includes all its declarations and the trailing metavariable solutions.
  It also captures the imported character type, integer formatter, and
  strictness lemma descriptors. The input exercises escaped literals, literal
  dispatch and fallback, scoped bindings, and dependent record projections.
- The lossless snapshot captures the complete concrete tree, including
  node kinds, nesting, byte ranges, module arguments, erasure annotations,
  and field order. The existing byte reconstruction tests continue to cover
  lexical fidelity independently.

Replay the same 142 dump mutations selected from the regions newly reached
on `e10ba73`. Use the original instrumented implementations and run each
mutation against its updated native dump test executable. Combine the
results with existing detections from the earlier replay. Both updated dump
suites pass with mutation disabled. All 107 previously confirmed output
changes fail the new snapshots. The fixtures expose 12 additional changes.

| Dump | Replayed | Detected before | Detected after | Survived after |
| --- | ---: | ---: | ---: | ---: |
| HIR | 73 | 4 | 55 | 18 |
| Lossless syntax | 69 | 0 | 68 | 1 |
| Total | 142 | 4 | 123 | 19 |

The replay had zero timeouts. The mutant-by-mutant comparison is in
`.tools/dump_sensitivity/test_replay_final.jsonl` in the measurement workspace.

The implementation updates on `main` brought the coverage denominator to
9,907 decision outcomes across 95 instrumented implementations. The initial
snapshot change reached 8,897 outcomes on that implementation. The follow-up
exercises diagnostic locations, concrete bindings and dump limits, and import
cache invalidation and admission. `./x cover` reached 8,917 / 9,907 outcomes
(90.01%) with zero skipped counter points. The dump replay retains all 123
detections after these additions.
