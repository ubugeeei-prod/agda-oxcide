# Check gluing for composition in a universe

Embed the [pinned HCompU module](https://github.com/agda/agda/blob/3d04bacca842729f9c0869b9287256321b5f450f/src/data/lib/prim/Agda/Builtin/Cubical/HCompU.agda)
and check all its definitions, including the transport proof. Require its
exact source for binding the new primitives and TRANSPPROOF. A loader can
supply a different file of the same name. Retain the upstream MIT notice
whose SHA-256 matches the fixture manifest.

As in Agda's `check_glueU`, require all arguments and check the base
against the side transported backwards on each face. On the total face
gluing returns the side and ungluing transports backwards. Otherwise
ungluing an introduction projects the base. Reflection keeps the existing
restriction on introducing Kan operations without checking their boundaries.

For `primFaceForall`, remove the bound variable in both polarities from
the face formula by replacing either literal with zero. Distributivity
then drops precisely the conjunctions containing it. A neutral atom that
may mention the variable keeps the quantifier stuck.

Agda 2.8.0 and agx agree on the natural number round trip, total face,
backwards transport, quantification, wrong base and partial application
examples in `elab_test.ml`. See the [timing control](../bench/history/2026_12_12_rewrite_proofs_and_imports/README.md#universe-gluing).
These executable checks leave general Kan reduction for a composition
inside the universe and formal refinement of the implementation open.
