# Refine dependent constructor indices

In `Data.List.Relation.Unary.All.Properties`, the second `here` pattern
compares two membership witnesses that are both headed by `here refl`.
The proof inside `here` relates the list head to the selected element.
Ordinary index unification reaches `x = x` before using that dependency
and correctly refuses deletion under `--without-K`.
[Agda 2.8.0 without-K restrictions](https://agda.readthedocs.io/en/v2.8.0/language/without-k.html)

On that refusal, try a fresh telescope of symbolic indices. Expand
shared constructor heads and solve their result indices in the new
telescope. An inner `refl` can now solve an equation between different
symbolic slots. Each proposed substitution is checked by conversion.
Expansion uses checked fully applied constructors of data types.
Solving an index can substitute a fresh variable or invert an
unindexed constructor. Actual clause slots and metavariables stay
outside this refinement.

The reduced equations retain one pair of endpoints for each remaining
symbolic slot. Reconstruct both original endpoints and all expanded
fields from these pairs and validate them by conversion before retrying
the original unifier. The retry uses the original restriction on
reflexive equations. The symbolic telescope is bounded to 64 slots, and
the checker's fuel charges the reductions and traversal.

The colocated safe specification shows that an equality in a nested
constructor determines an earlier argument by path induction. The
executable negative case uses an equality between the same index inside
the nested constructor and remains stuck, as does the direct axiom-K
example. These check the selected fragment of proof-relevant
injectivity. Agda's unifier also handles more general dependent
telescopes.

[Fixture replay and accepted controls](../bench/history/2026_12_11_dependent_constructor_indices/README.md)
