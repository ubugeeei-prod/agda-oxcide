# Native boundary test coverage

The coverage driver built the 97 implementations under `lib/` and
`agda-oxcide/` in a release-profile mirror at
`fe4ab7d0071c1679498f438a82181ec1537d0353`. The full `@runtest` alias
passed with zero skipped instrumentation points.

| Measured revision | Lines reached | Decision outcomes reached |
| --- | ---: | ---: |
| `f4b91f8` | 18,109 / 18,927 (95.68%) | 8,961 / 9,959 (89.98%) |
| `fe4ab7d` | 18,112 / 18,927 (95.69%) | 8,966 / 9,959 (90.03%) |

The CLI cases exercise rejection of checked level values and axiom references,
and both sides of the Boolean lowering budget. In `native/lower.ml`, reached
outcomes rose from 16 to 19 of 22. Lowering the refused Boolean body also reached
one additional outcome in `native/lower_bool.ml`. The development suite changed
between runs, and the later report records one additional outcome in `lib/snap`.

The command was `./x --system --output compact --color never cover`. Both
runs used OxCaml `5.4.0-ox9`, Dune `3.22.2+ox`, macOS 26.4.1 on Apple M5 Pro,
and `DUNE_JOBS=4` in a clean detached worktree.

[Coverage report by file](coverage.json)
