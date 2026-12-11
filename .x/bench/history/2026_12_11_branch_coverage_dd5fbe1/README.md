# Native test coverage at dd5fbe1

The coverage driver built all 99 implementation files under `lib/` and
`agda-oxcide/` in a release-profile mirror and ran the full `@runtest` alias.
The run completed successfully with zero skipped instrumentation points.

| Measured revision | Lines reached | Decision outcomes reached |
| --- | ---: | ---: |
| `4ed925ec8561fa1f006ca2d4f5d8d460c25832d5` | 19,395 / 20,201 (96.01%) | 9,598 / 10,639 (90.22%) |
| `dd5fbe16671bf14f7de20709b7fb1d4f2f926a27` | 20,106 / 20,945 (95.99%) | 10,016 / 11,097 (90.26%) |

The ratios are flat. Between the runs, 310 commits added 744 instrumented
lines and 458 decision outcomes. Tests reached 711 more lines and 418 more
outcomes, so the unreached counts rose from 806 to 839 lines and from 1,041
to 1,081 outcomes. The new `native/lower_entry.ml` is fully reached (14
lines, 7 outcomes).

Reached outcomes rose most in `elab/termination.ml` (178 to 241, of 212 and
285), `core/eval.ml` (359 to 405, of 376 and 430), `parse/grammar.ml` (351
to 396, of 373 and 422), `elab/pragmas.ml` (200 to 236, of 220 and 270), and
`elab/heads.ml` (397 to 431, of 428 and 463). Unreached outcomes grew most
in `elab/pragmas.ml` (20 to 34), `elab/termination.ml` (34 to 44),
`elab/session.ml` (8 to 17), `core/eval.ml` (17 to 25), and
`elab/patterns.ml` (23 to 28). They fell most in `lsp/sync.ml` (11 to 7) and
`check/check.ml` (14 to 10). `native/lower_bool.ml` and `native/lower_nat.ml`
lost reached outcomes (62 to 57 and 58 to 53) while shrinking by 7 outcomes
each.

The run used a dedicated Blacksmith Testbox,
`tbx_01m9jf66bh3v0n158nc96tnwyc`, on the `blacksmith-32vcpu-ubuntu-2404`
runner: 32 AMD EPYC vCPUs, 113 GB of memory, Ubuntu 24.04.4, and Linux
6.6.141 on x86-64. The box checked out `dd5fbe1` with a clean working tree.
Its pinned switch reported `ocamlopt` 5.4.0+ox and Dune 3.22.2. The command
was `nix run .#x -- --output compact --color never cover --missed` with
Dune's default job count. The `4ed925e` run used Apple Silicon macOS, so the
two rows also differ by platform.

[Coverage report by file](coverage.json)
