# Cross-check broken derivations against Agda

Extend the seven controls in [0756](0756_selfhosting_proof_controls.md)
with nine changes to the actual kernel, context, pattern and record
specifications. In particular, a checker must catch a missing variable
clause, a refinement that preserves the old value, a missing hidden-field
rewrite, and a record reconstruction that relies on disabled eta.

Some changes break a later theorem. Anchor the expected diagnostic to
that clause instead of counting intervening lines. Keep the six original
sources as explicit sandbox inputs and check them before the variants.
The reference, cached, native and projection evaluators accepted the
originals and rejected all 16 variants. In the nine new controls, pinned
Agda 2.8.0 reported seven unequal terms and two coverage errors.
