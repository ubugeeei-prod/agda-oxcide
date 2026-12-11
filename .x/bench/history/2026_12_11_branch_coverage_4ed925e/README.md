# Native test coverage at 4ed925e

The coverage driver built all 98 implementation files under `lib/` and
`agda-oxcide/` in a release-profile mirror and ran the full `@runtest` alias.
Both runs completed successfully with zero skipped instrumentation points.

| Measured revision | Lines reached | Decision outcomes reached |
| --- | ---: | ---: |
| `3911207b2944a57c41679c37ef4f1db5975aeb67` | 19,102 / 19,993 (95.54%) | 9,405 / 10,535 (89.27%) |
| `4ed925ec8561fa1f006ca2d4f5d8d460c25832d5` | 19,395 / 20,201 (96.01%) | 9,598 / 10,639 (90.22%) |

The implementation and test suites differ between the runs. The test lane
added boundary and snapshot cases for linting, formatting, proof search,
the language server, the workspace, pattern synonyms, the lexer, text
positions, HIR dumps, and the command line. Other lanes changed the parser,
the elaborator, and several libraries in the same interval, so the totals do
not isolate one source of change.

Reached outcomes rose most in `lsp/sync.ml` (77 to 95 of 108 and 106),
`lsp/document_imports.ml` (36 to 48 of 54), `workspace/workspace.ml` (26 to
36 of 37 and 37), `elab/synonyms.ml` (33 to 42 of 49), and
`elab/synonym_terms.ml` (12 to 19 of 23). A run at `585a1d6` with
`DUNE_JOBS=6` failed because two instrumented `agda_categories` conformance
cases exceeded their 15-second subprocess timeout while other lanes loaded the
machine. Such a run writes no report, and its counts are not recorded here.

Both recorded runs used a detached worktree on an Apple M5 Pro running macOS
26.4.1, with OxCaml `5.4.0-ox9` and Dune `3.22.2+ox`. The command was
`./x --output compact --color never cover --missed`, with `DUNE_ROOT` set to
the worktree. The first run used `DUNE_JOBS=6` and the second `DUNE_JOBS=4`.

[Coverage report by file](coverage.json)
