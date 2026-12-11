# Native test coverage at 0f6fa2c

The coverage driver built every implementation file under `lib/` and
`agda-oxcide/` (108 at 0f6fa2c, 103 at d17619e) in a release-profile mirror
and ran the full `@runtest` alias. The run completed with zero skipped
instrumentation points.

| Measured revision | Lines reached | Decision outcomes reached |
| --- | ---: | ---: |
| `0431f26e6d780d7813956bd5b0dec8564fdb9983` | 20,115 / 20,954 (96.00%) | 10,019 / 11,100 (90.26%) |
| `d17619e7e5863b4ad702f4558da4ea3a7eac37a7` | 23,337 / 24,508 (95.22%) | 11,640 / 13,044 (89.24%) |
| `a2d3cf8f` (start of this round) | 23,568 / 24,777 (95.12%) | 11,746 / 13,178 (89.13%) |
| `6876ea159dc5ebc78445140cc0620dc2a13a73b5` | 24,745 / 25,864 (95.67%) | 12,426 / 13,812 (89.97%) |
| `0f6fa2cf6ef7066bd77bb93e685d3541133596a6` | 26,749 / 27,875 (95.96%) | 13,439 / 14,928 (90.03%) |

Every row comes from the same kind of machine as the d17619e record: a
dedicated Blacksmith testbox with 32 vCPU x86_64 Linux, OxCaml `5.4.0-ox9`,
and Agda 2.8.0 from the pinned Nix environment. Each of the last three
revisions was checked out into a clean `git worktree` on the box, which linked
the box's hydrated switch and fixture submodules. The command was
`nix run .#x -- --output compact --color never cover --missed`. Revisions
5ddd692 and 2debe17 are not in the table. At each of them, fixture tests in
`.x/fixtures` failed on main, so the driver reported nothing.

Between d17619e and 0f6fa2c the implementation grew by 3,367 lines and 1,884
outcomes. Reached outcomes rose by 1,799, which lifted the reached share
from 89.24% to 90.03%. Lines rose from 95.22% to 95.96%. Neither share is
yet back to the 0431f26 levels of 96.00% and 90.26%. The new files are
`metaprograms.ml`, `quotation.ml`, `sizes.ml`, `agda_lib.ml`, and
`size_solver.ml`.

The coverage lane's tests drove most of the per-file movement below. The
instance lane also changed `instances.ml` in this interval. Mutation testing
with the module filtered to one file killed 29 of 63 mutants of
`declaration_warnings.ml` before the new tests and 56 of 76 after. The file
grew while the tests were added. For `options.ml`, it killed 142 of 196 mutants
before and 174 of 196 after. Most of the remaining `options.ml` survivors flip
the default of a flag that agx honours. Only the display output would show such
a change.

| File | Lines missed, d17619e | Lines missed, 0f6fa2c | Outcomes missed, d17619e | Outcomes missed, 0f6fa2c |
| --- | ---: | ---: | ---: | ---: |
| `agda-oxcide/semantics/elab/instances.ml` | 119 | 14 | 93 | 20 |
| `agda-oxcide/semantics/elab/warning_triggers.ml` | 12 | 1 | 16 | 3 |
| `agda-oxcide/semantics/elab/declaration_warnings.ml` | 18 | 0 | 16 | 0 |
| `agda-oxcide/semantics/elab/options.ml` | 20 | 0 | 19 | 0 |
| `agda-oxcide/semantics/elab/termination.ml` | 76 | 65 | 71 | 63 |
| `agda-oxcide/semantics/elab/elab.ml` | 21 | 18 | 26 | 26 |
| `agda-oxcide/semantics/core/eval.ml` | 39 | 26 | 41 | 31 |
| `agda-oxcide/semantics/elab/declarations.ml` | 51 | 31 | 47 | 40 |
| `lib/mirror/mirror.ml` | 10 | 3 | 12 | 7 |
| `lib/cover/cover.ml` | 5 | 2 | 12 | 8 |
| `lib/snap/snap.ml` | 7 | 6 | 18 | 14 |

[Coverage report by file](coverage.json)
