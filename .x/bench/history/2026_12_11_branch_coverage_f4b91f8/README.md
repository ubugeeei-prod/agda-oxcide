# Native test coverage at f4b91f8

The coverage driver built all 97 implementation files under `lib/` and
`agda-oxcide/` in a release-profile mirror and ran the full `@runtest` alias.
The run completed successfully with zero skipped instrumentation points.

| Measured revision | Instrumented files | Lines reached | Decision outcomes reached |
| --- | ---: | ---: | ---: |
| Suite changes on `acc4fcb` | 94 | 17,654 / 18,428 (95.80%) | 8,749 / 9,694 (90.25%) |
| `f4b91f8c6515ea7d58943691dbcf36c03807c42c` | 97 | 18,109 / 18,927 (95.68%) | 8,961 / 9,959 (89.98%) |

The implementation and test suites differ between the runs. The earlier
counts come from the [coverage decision](../../../decisions/0334_reach_ninety_percent_branch_coverage.md).

The current run used a clean detached worktree on an Apple M5 Pro running
macOS 26.4.1. The local opam switch used OxCaml `5.4.0-ox9` and Dune
`3.22.2+ox`. The command was
`./x --system --output compact --color never cover`, with `DUNE_ROOT`
set to the detached worktree and `DUNE_JOBS=4`.

[Coverage report by file](coverage.json)
