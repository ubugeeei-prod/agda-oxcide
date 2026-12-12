# Transport through Glue on the two endpoint faces

Implement the head computation of Agda 2.8.0's
[doGlueKanOp](https://github.com/agda/agda/blob/3d04bacca842729f9c0869b9287256321b5f450f/src/full/Agda/TypeChecking/Primitive/Cubical/Glue.hs)
at extent zero for a system on `i ∨ ~ i` in either order. Both endpoints
are total. No face holds uniformly in the fresh variable, so the base
composition becomes ordinary transport. At extent zero the embedded
`equivProof` selects the centre of the fibre.

Apply the initial equivalence to the transported element, transport its
image along the base family using the base level line, then take the
first projection of the centre of the final equivalence's fibre.
Resolve the Sigma and isEquiv projections while checking the embedded
primitive. Open a named family on a fresh variable just like a lambda.
Keep the existing depth budget for nested transports. A nonzero neutral
extent, other face formulas and elimination through unglue remain open.

Agda and agx accept transport through the natural number identity
equivalence in reversed face order and reject a successor as the answer.
The univalence computation in chapter 45 example 17 and the 21
definitions in Cubical.Core.Glue check. Example 22 now needs computation
on an indexed transport. [Corpus and timing](../bench/history/2026_12_12_rewrite_proofs_and_imports/README.md#transport-on-the-two-endpoint-faces)
