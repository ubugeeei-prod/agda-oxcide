# Native test coverage at d17619e

The coverage driver built every implementation file under `lib/` and
`agda-oxcide/` (103 at d17619e, 99 at 0431f26) in a release-profile mirror
and ran the full `@runtest` alias. Each run completed with zero skipped
instrumentation points.

| Measured revision | Lines reached | Decision outcomes reached |
| --- | ---: | ---: |
| `0431f26e6d780d7813956bd5b0dec8564fdb9983` | 20,115 / 20,954 (96.00%) | 10,019 / 11,100 (90.26%) |
| `b2d733af` (start of this test round) | 20,149 / 20,988 (96.00%) | 10,029 / 11,112 (90.25%) |
| `d17619e7e5863b4ad702f4558da4ea3a7eac37a7` | 23,337 / 24,508 (95.22%) | 11,640 / 13,044 (89.24%) |

All three rows come from one dedicated Blacksmith testbox: 32 vCPU x86_64
Linux, OxCaml `5.4.0-ox9`, and Agda 2.8.0 from the pinned Nix environment.
0431f26 and d17619e were each checked out into a clean `git worktree` on
the box. Each linked the box's hydrated switch and fixture submodules, and
ran `nix run .#x -- --output compact --color never cover --missed`. The
0431f26 rerun reproduces the earlier record exactly.

Reached outcomes rose by 1,621, but the reached share fell by one point.
Between the two revisions the implementation grew by 3,554 lines and 1,944
outcomes. The new code includes instance search with overlap rules,
abstract and opaque blocks, Agda's warnings and `--warning=error`,
coinduction, and strict positivity across mutual datatypes, which together
add four new files. The lanes that added it wrote tests for it, but less
than all of it. `instances.ml` alone went from 20 to 93 unreached outcomes.

The test lane's commits in this interval reached the do-notation scan of
generalizable variables (`generalization.ml`, 31 to 41 unreached outcomes
after the file also grew), clause and pattern errors (`clauses.ml` 54 to 47,
`patterns.ml` 28 to 23), instance search under hidden binders, each overlap
pragma, `--no-qualified-instances`, erased instance arguments, the `--safe`
pragma refusals, malformed `EQUALITY` shapes, and row validation, tree
views, and related labels in `lib/`. Mutation testing of `indices.ml`
against the indices, clauses, and patterns tests went from 104 to 107
killed of 184 mutants. The three newly killed mutants accepted a lambda
index as eta-contractible when it applied its binders out of order.

[Coverage report by file](coverage.json)
