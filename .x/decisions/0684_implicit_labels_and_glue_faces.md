# Check the Reflection and Glue prerequisites of Univalence

Agda 2.8.0 accepts a hidden pattern synonym parameter written with a
repeated label, as in Cubical.Reflection.Base. It rejects a label
different from the bound variable. Compare the spellings at the parser
boundary and pass the bound token to the existing pattern and expression
expansion. The original tokens stay in syntax storage. Instance
parameters with labels require separate scope checks and remain open.

The next consumer, uaIdEquiv, compares a pair of projections from a
partial system against constant partial elements. For primGlue compare
the ordinary prefix through the face first. Check the partial type and
equivalence under each satisfying face assignment. When a partial
argument itself needs inference, solve it as a whole. Applying it to
an erased proof too early left an unsolved implicit in Core.Glue.

Agda 2.8.0 and agx both check the projected constant pair and reject
changing just the equivalence on one face. Reflection.Base checks nine
definitions. The next unsupported case is a generated projection
in unquoteDef.
[Control timings](../bench/history/2026_12_12_rewrite_proofs_and_imports/README.md#implicit-labels-and-glue-projections)
