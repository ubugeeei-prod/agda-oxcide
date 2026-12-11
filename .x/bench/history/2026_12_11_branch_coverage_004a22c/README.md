# Native test coverage at 004a22c

The coverage driver built every implementation file under `lib/` and
`agda-oxcide/` (108 at 004a22c) in a release-profile mirror and ran the full
`@runtest` alias. The run completed with zero skipped instrumentation points.

| Measured revision | Lines reached | Decision outcomes reached |
| --- | ---: | ---: |
| `0431f26e6d780d7813956bd5b0dec8564fdb9983` | 20,115 / 20,954 (96.00%) | 10,019 / 11,100 (90.26%) |
| `0f6fa2cf6ef7066bd77bb93e685d3541133596a6` | 26,749 / 27,875 (95.96%) | 13,439 / 14,928 (90.03%) |
| `f7c56638d5dd78099afe1dd6df461c9ea41f02fb` (start of this round) | 26,758 / 27,884 (95.96%) | 13,442 / 14,932 (90.02%) |
| `d95ee90a63b5f6d8688a9cdf55dcee596ce8c8df` | 27,478 / 28,573 (96.17%) | 13,838 / 15,279 (90.57%) |
| `004a22c05e9f5799d6538a8ec157ba7d5818e704` | 27,907 / 29,016 (96.18%) | 13,999 / 15,453 (90.59%) |

Every row comes from the same kind of machine as the earlier records: a
dedicated Blacksmith testbox with 32 vCPU x86_64 Linux, OxCaml `5.4.0-ox9`,
and Agda 2.8.0 from the pinned Nix environment. Each of the last three
revisions was checked out into a clean `git worktree` on the box, which linked
the box's hydrated switch and fixture submodules. The command was
`nix run .#x -- --output compact --color never cover --missed`.

Between f7c5663 and 004a22c the implementation grew by 1,132 lines and 521
outcomes. Reached outcomes rose by 557, which lifted the reached share from
90.02% to 90.59%. Lines rose from 95.96% to 96.18%. Both shares are now above
the 0431f26 levels of 96.00% and 90.26%.

The coverage lane's tests drove the movement below. Other lanes changed
`unify.ml`, `termination.ml`, `positivity.ml`, `pragmas.ml`, and
`expression.ml` in this interval, so their totals grew. The size-related
tests in `indices_test.ml` reach lines that the feature suite already reached.

| File | Lines missed, f7c5663 | Lines missed, 004a22c | Outcomes missed, f7c5663 | Outcomes missed, 004a22c |
| --- | ---: | ---: | ---: | ---: |
| `lib/size_solver/size_solver.ml` | 32 | 19 | 47 | 28 |
| `agda-oxcide/semantics/elab/sizes.ml` | 65 | 57 | 91 | 80 |
| `agda-oxcide/semantics/core/unify.ml` | 70 | 62 | 112 | 107 |
| `agda-oxcide/semantics/elab/pragmas.ml` | 31 | 31 | 58 | 50 |
| `agda-oxcide/semantics/dump/hir_dump.ml` | 40 | 31 | 35 | 28 |
| `agda-oxcide/semantics/elab/expression.ml` | 80 | 73 | 56 | 54 |
| `lib/size_change/size_change.ml` | 3 | 2 | 12 | 5 |
| `lib/snap/snap.ml` | 6 | 5 | 15 | 11 |
| `agda-oxcide/native/lower_nat.ml` | 9 | 7 | 24 | 18 |
| `agda-oxcide/native/lower_bool.ml` | 7 | 6 | 21 | 19 |

`./x mutate FILE.ml [TEST...]` now mutates one implementation file against
the tests it names. With the module's own tests, mutation testing killed 120
of 188 mutants of `positivity.ml` before the new tests. After them, it killed
134 of 197. The file grew while the tests were added, and the tests also
cover the positivity of parameters. The new survivors at lines 81 to 83 of
`positivity.ml` belong to the recursive-occurrence branch. After b35bfd35
the new tests no longer reach that branch. For `size_solver.ml`, it killed
124 of 196 mutants before and 133 of 196 after. The survivors in
`implies` are equivalent mutants. When the implication check lets a
constraint through, the solver's next round rejects the same constraint.

This round also fixed a wrong acceptance (a809c56d). An `ETA` pragma used
to give eta to a coinductive record that was declared `no-eta-equality`.
Agda 2.8.0 ignores the pragma with a warning instead.

[Coverage report by file](coverage.json)
