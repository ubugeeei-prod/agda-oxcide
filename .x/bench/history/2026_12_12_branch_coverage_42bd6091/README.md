# Native test coverage at 42bd609

The coverage driver built every implementation file under `lib/` and
`agda-oxcide/` in a release-profile mirror and ran the full `@runtest` alias.
Each run completed with zero skipped instrumentation points.

| Measured revision | Lines reached | Decision outcomes reached |
| --- | ---: | ---: |
| `3a3ffeb94afbabd9f2de7f810b9a74266695649e` (previous record) | 29,985 / 31,180 (96.17%) | 14,924 / 16,484 (90.54%) |
| `d619223aeb45ac62e29a43cc0bfa77c8a016eb8a` (start of this round) | 30,146 / 31,443 (95.87%) | 14,990 / 16,611 (90.24%) |
| `6b456bc43b5d8ff366771083b5ff83f016e3b390` | 31,076 / 32,336 (96.10%) | 15,408 / 17,009 (90.59%) |
| `42bd6091956d7f9875ef087091ff39ac2dd16280` | 31,265 / 32,531 (96.11%) | 15,501 / 17,122 (90.53%) |

The runs used the same setup as the earlier records: a dedicated Blacksmith
testbox with 32 vCPU x86_64 Linux, OxCaml `5.4.0-ox9`, and Agda 2.8.0 from
the pinned Nix environment. Each revision was checked out into a clean
`git worktree` on the box, which linked the box's hydrated switch and
fixture submodules. The command was
`nix run .#x -- --output compact --color never cover --missed`.

Between d619223 and 42bd609 the implementation grew by 1,088 lines and 511
outcomes. Macros and `unquoteDecl` in `metaprograms.ml`, the size-change
orders of termination checking, and positivity's occurrence graph added
most of that growth. The missed outcomes stayed at
1,621, and the missed lines fell from 1,297 to 1,266.

| File | Outcomes missed, d619223 | Outcomes missed, 42bd609 |
| --- | ---: | ---: |
| `agda-oxcide/semantics/elab/rewriting.ml` | 54 of 170 | 43 of 170 |
| `agda-oxcide/semantics/core/unify.ml` | 152 of 1,091 | 143 of 1,128 |
| `agda-oxcide/semantics/elab/declarations.ml` | 38 of 409 | 34 of 411 |
| `agda-oxcide/semantics/elab/sizes.ml` | 78 of 434 | 76 of 434 |

The tests check behaviour against pinned Agda 2.8.0. They cover:

- the variables of a rewrite rule below binders and module parameters;
- systems compared on faces against variables and against atoms that are
  no variables;
- neutral path applications against other heads and variables;
- the hidden arguments of macros;
- reflected de Bruijn indices in clauses and `where` blocks;
- size maxima;
- overloaded projections at function types.

`copies_list_prefix` in `unify.ml`, about 100 lines, is no longer reached.
Since 4662369, two calls stuck on any function's missing clauses are
compared by their arguments, so the suffix recovery no longer receives its
postponed equations.

Fixes made while probing:

- A system compared on a face whose atom is not a variable recursed until
  the checking budget ran out. It now follows upstream's `forallFaceMaps`.
- agx was stricter than Agda in three cases, now fixed. An `unfolding`
  clause that names something out of scope or not a definition now only
  warns. A parenthesised pattern head such as `((suc) x)` now applies. A
  named hidden lambda binder `λ {A = B : Set}` is now accepted, with or
  without a type, in an inferred lambda. The fourth case,
  `f (suc (suc n)) = f 0`, was already accepted after the termination
  rewrite.

Mutation testing ran `./x mutate FILE.ml` on `positivity.ml` at 361cb2d,
after the positivity rewrite. There were 246 mutants: 162 were killed, 16
timed out, and 68 survived. The positivity lane added tests for the
survivors that can change a verdict, in 21de97b. It explained the others
as message-only changes or as tick, growth, and tie-break constants. The
termination lane measures `termination.ml` itself. `clauses.ml` waits for
the compatibility lane to replace the empty-case search of decision 0566.

Two wrong acceptances remain open:

- With `--erasure`, agx accepts the solution `X := T → Nat` for a run-time
  `X : Set` when `@0 T = Nat`. Evaluation unfolds the erased constant
  before the solution's erasure check sees it, and Agda's occurs check
  sees the name. A fix needs the evaluator to keep the name, so it went to
  the erasure lane.
- With `--cubical`, agx accepts `(λ j → f j) i` for `f : I → A`. Agda
  leaves the lambda's domain unsolved because `I → A` is not in `Set`.

[Coverage report by file](coverage.json)
