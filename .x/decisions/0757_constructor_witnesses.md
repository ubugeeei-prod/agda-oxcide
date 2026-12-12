# Keep irrelevant constructor evidence available for inference

At `15eb6fd5`, the standard library's `mkℚ-injective refl` required K
because splitting treated two erased fields as a reflexive index equation.
Skip a field when both sides are marked erased. Build the pending list
directly in the same reverse order. Keep the existing independent check
for certified index fields. In particular a repeated relevant variable can
still block the split under `--without-K`.

When opening the constructor, bind its irrelevant non-Prop field and
carry that variable under the erased head. This gives the existing
irrelevant-goal solver a scoped witness during comparison with an
implicit argument. The erased alias of the field can still be checked
for absurdity from its type. The solver cannot use its contents to
refine an index.

Agda 2.8.0 with `--double-check` and agx accept injectivity of the
relevant field for data, eta records and pattern records without eta.
They accept the reduced congruence example with two implicit witnesses.
Both reject recovering equality of the witnesses, eliminating a repeated
relevant variable without K, returning an irrelevant field in a relevant
position and branching on it. The error messages differ. The existing
empty-field tests still check delayed absurdity after refining another
argument.

At this revision the full `Data.Rational.Properties` check advances from line 93 to an
unsolved implicit argument at `uncurry mkℚ-cong` on line 99. Inference
through this higher-order call remains open. The
[paired measurements](../bench/history/2026_12_12_rewrite_proofs_and_imports/README.md#irrelevant-constructor-fields)
include the cost of opening fields.
