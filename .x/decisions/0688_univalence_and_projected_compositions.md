# Infer forced level raises and retain neutral projections

For a rigid level i, the equation max(i + a, ?j) = i + b forces ?j
to equal the target when a < b. Use the existing scoped solver in
either order. Equal offsets leave an upper bound, so choosing the
target would silently fill an ambiguous argument. Agda 2.8.0 accepts
the raised Lift universe and rejects the equal-offset examples.

A fully applied Glue type lives in Set at its side level. Recognize it
when transporting the domain of a function. A stuck Kan operation,
partial system or subtype elimination can also return a record. After
a projection, an application belongs to the projected field. Preserve
the eliminations in order. Replaying them as arguments to the primitive
raised an internal error in 33 Cubical checks. Agda and agx both accept
the projected Nat function in the regression test.

The pinned Univalence module checks all 89 definitions. Keep exact
diagnostics for the two downstream consumers as snapshots, since their
normal forms span several thousand bytes. Transport through Glue with
a nonzero extent remains open. See the [corpus and timing results](
../bench/history/2026_12_12_rewrite_proofs_and_imports/README.md#univalence-and-projected-compositions).

The 1,500-case differential now agrees on L605. Rechecking that
generated file with Agda 2.8.0 confirmed acceptance. Five cases with
offset metas or multiple atoms remain.
