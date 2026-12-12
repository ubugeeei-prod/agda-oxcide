# Search for omitted instances at the binder's quantity

At `df483268`, checking an application with a later explicit operand
entered compile-time mode for an omitted `@0` instance. Checking the same
instance after the last operand lost that mode. In agda2hs, the call to
`intToNat n` in `Haskell.Prim.List.take` therefore could not use the
enclosing function's erased proof of `IsNonNegativeInt n`.

Pass the binder to instance resolution, including when evidence for an
irrelevant argument waits for later operands. Use its quantity while
creating the obligation so a deferred search can recover the mode. Apply
the same rule to omitted record fields and to prerequisites during both
backtracking and commitment. Keep relevance independent. An erased local
remains unavailable for a run-time parameter.

Agda 2.8.0 accepted a copy of `Haskell/Prim/List.agda` with its library
flags. The fixed checker accepted all 30 definitions. Both checkers also
agree on the accept/reject results for a family stuck on a variable,
missing evidence, a subsequent run-time request, an erased field and
erased prerequisites with and without backtracking. On a run-time use
of erased evidence, Agda can report an unresolved constraint while agx
reports a missing instance.

Rechecking the 28 affected entries of the [previous report](../bench/history/2026_12_12_branch_coverage_d2439b88/agda2hs/agda2hs.json)
individually with this change cleared the original failure in every case.
One file passed, 19 stopped at `Haskell/Prim/Double.agda:15` on floating
point literals, and eight reached an unresolved implicit argument at
`Haskell/Prim/Monoid.agda:78`. The latter still needs investigation.
See the [successful check comparison](../bench/history/2026_12_12_erased_instance_arguments/README.md).
