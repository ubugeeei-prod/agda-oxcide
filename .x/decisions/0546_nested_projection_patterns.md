# Invert projections of projections in metavariable spines

A metavariable applied to `fst p` and `snd p` already counted as a pattern
because agx took each projection of a variable as an argument of its own.
`Categories.Category.Monoidal.Utilities` (61:31) applies `assocˡ _ _ _`
against `Product C (Product C C)`. In that equation, the middle category
occurs only under two projections: the hom-sets of the nested products
apply its fields to `snd (fst a)` and `fst (snd a)`. The equation stayed
postponed, so the module and the 67 categories modules that import it
stopped at an unsolved metavariable. Pinned Agda 2.8.0 solves it.

The inversion now also takes a projection of a projection of a variable
for an argument when neither the variable nor the inner projection is an
argument too. The two would overlap, and the solution would not be unique.
Keys stay negative and below a per-variable base. A field `f` is coded `f`,
and the field `g` of `f` is coded `4096 + f * 4096 + g`. The base is
`4096 * 4097`, so the codes are distinct and stay below it. Renaming tries
the nested key before the single one unless the inner projection is itself
an argument. In that case, `snd (fst p)` is renamed as a projection of
that argument. The `rename.agda` model of key injectivity is generic in
the base. Its comment now describes the coding, which remains unmodeled.

Deeper paths are still not inverted. The conformance suite now expects
`2-Category` to check and checks `Monoidal.Utilities` (338 definitions) in
place of `Bicategory.Construction.Spans`. Spans now reaches
`Categories.Bicategory`, whose `enriched` field exhausts the checking budget
when its projection type is quoted. That cost does not depend on this change.
Box corpus with `--jobs 28`: categories go from 337 to 369, with 30 new
timeouts in the `Bicategory` family. Stdlib stays at 916, and the Agda prims
stay at 5. `BicartesianClosed` timed out under that load. Run alone, it takes
16 s with and without the change. Unit cases in `rename_test.ml` cover
the keys, overlap in both orders, renaming through either kind of key, and
escapes. `expression_test.ml` checks the reduced categories shape.
