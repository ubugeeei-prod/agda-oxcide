# Native test coverage at 0431f26

The coverage driver built all 99 implementation files under `lib/` and
`agda-oxcide/` in a release-profile mirror and ran the full `@runtest` alias.
The run completed successfully with zero skipped instrumentation points.

| Measured revision | Lines reached | Decision outcomes reached |
| --- | ---: | ---: |
| `4ed925ec8561fa1f006ca2d4f5d8d460c25832d5` | 19,395 / 20,201 (96.01%) | 9,598 / 10,639 (90.22%) |
| `0431f26e6d780d7813956bd5b0dec8564fdb9983` | 20,115 / 20,954 (96.00%) | 10,019 / 11,100 (90.26%) |

The implementation and test suites differ between the runs. In this
interval the test lane added owned rejection fixtures in 16 categories,
checked against pinned Agda, along with indices, literal-range, JSON, and
JSON-RPC cases. Other lanes extended the elaborator, the parser, and the
evaluator in the same interval and added their own tests, so the totals do
not isolate one source of change. The implementation grew by 753 lines and
461 outcomes. The reached share stayed level.

Reached outcomes rose most in `elab/termination.ml` (178 to 241 of 212 and
285), `core/eval.ml` (359 to 405 of 376 and 430), `parse/grammar.ml` (351
to 396 of 373 and 422), `elab/pragmas.ml` (200 to 236 of 220 and 270), and
`elab/heads.ml` (397 to 431 of 428 and 463).

The run used a dedicated Blacksmith testbox: 32 vCPU x86_64 Linux 6.6,
OxCaml `5.4.0-ox9`, and Agda 2.8.0 from the pinned Nix environment. The
command was `nix run .#x -- --output compact --color never cover --missed`,
run on the synchronized checkout of that revision. The 4ed925e row was
measured on an Apple M5 Pro running macOS, so the platforms differ.

Two local runs on the loaded development machine did not produce a report.
One mirror build stalled after an unrelated process kill. The other failed
the bench dashboard test because macOS `/sbin/sha256sum` was found before
the Nix coreutils on `PATH`. The test passes with the Nix `PATH`.

[Coverage report by file](coverage.json)
