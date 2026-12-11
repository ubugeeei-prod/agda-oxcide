# Native test coverage at 3a3ffeb

The coverage driver built every implementation file under `lib/` and
`agda-oxcide/` in a release-profile mirror and ran the full `@runtest` alias.
Each run completed with zero skipped instrumentation points.

| Measured revision | Lines reached | Decision outcomes reached |
| --- | ---: | ---: |
| `004a22c05e9f5799d6538a8ec157ba7d5818e704` (previous record) | 27,907 / 29,016 (96.18%) | 13,999 / 15,453 (90.59%) |
| `6c5b57348dbf5ae779cf350be0c942a5db09b97e` (start of this round) | 28,444 / 29,614 (96.05%) | 14,272 / 15,814 (90.25%) |
| `ec5609784c7467d15394109e5f71a51162286688` | 29,667 / 30,922 (95.94%) | 14,755 / 16,363 (90.17%) |
| `2877a99bed9b43660fff61a873c5123d2b5652ab` | 29,979 / 31,180 (96.15%) | 14,922 / 16,484 (90.52%) |
| `3a3ffeb94afbabd9f2de7f810b9a74266695649e` | 29,985 / 31,180 (96.17%) | 14,924 / 16,484 (90.54%) |

The runs used the same kind of machine as the earlier records: a dedicated
Blacksmith testbox with 32 vCPU x86_64 Linux, OxCaml `5.4.0-ox9`, and Agda
2.8.0 from the pinned Nix environment. Each revision was checked out into a
clean `git worktree` on the box, which linked the box's hydrated switch and
fixture submodules. The command was
`nix run .#x -- --output compact --color never cover --missed`.

Between 004a22c and 6c5b573, rewriting landed with 54 outcomes that no test
reached. Between 6c5b573 and ec56097, the implementation grew by 549
outcomes. Cubical paths and systems, macros, and the termination rewrite
added most of that growth, and the outcomes that no test reached rose by 66.
This lane's tests then lowered the missed outcomes from 1,608 to 1,560.
They also lowered the missed lines from 1,255 to 1,195, while the code grew
by another 258 lines.

| File | Outcomes missed, 6c5b573 | Outcomes missed, 3a3ffeb |
| --- | ---: | ---: |
| `agda-oxcide/semantics/dump/hir_dump.ml` | 28 | 22 |
| `agda-oxcide/semantics/core/print.ml` | 8 | 3 |
| `agda-oxcide/semantics/elab/pragmas.ml` | 50 | 43 |
| `agda-oxcide/semantics/elab/heads.ml` | 41 | 39 |
| `agda-oxcide/semantics/elab/abstraction.ml` | 23 | 21 |

Other files moved with the other lanes' code as well as these tests.

The tests check behaviour against pinned Agda 2.8.0. They cover the builtin
shapes of `SIGMA`, `EQUALITY`, `INFINITY`, and `SHARP`, and smaller numerals
below a literal pattern. They cover record updates under a metavariable and
overloaded projections that no visible argument chooses. They also cover
`Prop ℓ` in with-abstraction and generalization, and a constructor that is
also a pattern synonym. In cubical code, they cover partial elements and path
applications on either side of a comparison. A few unit tests cover printing
the special sorts and the order of copied names.

Mutation testing ran `./x mutate FILE.ml`, which uses the tests beside the
file:

- `clauses.ml` at 6c5b573: 406 mutants. 243 were killed, 8 timed out, and
  155 survived. Most survivors skip `Core.tick`, or they change warnings and
  undecided answers rather than acceptance. The empty-case proof of decision
  0566 has survivors in its candidate choice and depth bound. Decision 0467
  makes any split choice sound. A deeper search would accept more than Agda,
  and no test checks that.
- `termination.ml` at 3a3ffeb, after the termination lane rewrote it: 564
  mutants. 320 were killed, 4 timed out, and 240 survived. 25 survivors
  skip a call. The others alter offsets, bounds, and operands throughout,
  so the tests beside the file leave much of the call-matrix construction
  unchecked. The survivor list went to the termination lane.
- `positivity.ml` at 049776b: 197 mutants. 135 were killed, 9 timed out,
  and 53 survived. The positivity lane is replacing the file, so the
  survivor list went to that lane.

Probing against Agda found one wrong acceptance, which was reported to
the lane that owns erasure. With `--erasure`, agx accepts the solution
`X := T → Nat` for a run-time metavariable `X : Set` when `@0 T : Set`.
Agda 2.8.0 rejects it because part of the solution was created in an
erased context. Agda accepts `X := T` itself.

`bench_test` failed with "source snapshot changed" outside the Nix shell on
macOS. The BSD `sha256sum` there prints its usage and exits 1 for
`--check --status` when it has no file operand. 6c5b5734 names standard
input as `-`, which both BSD and GNU accept. The test passed on the Linux
testbox before and after the fix.

[Coverage report by file](coverage.json)
