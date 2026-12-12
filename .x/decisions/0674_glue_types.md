# Glue types and the image of a partial element

Embed [Agda 2.8.0's Glue module](https://github.com/agda/agda/blob/3d04bacca842729f9c0869b9287256321b5f450f/src/data/lib/prim/Agda/Builtin/Cubical/Glue.agda)
under the same source and license checks as HCompU and Equiv. The module
reexports the equivalence definitions. Use the checked `equivFun` with
the partial type as domain and the base type as codomain.

Follow Agda's `check_glue` and `Primitive.Cubical.Glue`. A fully applied
introduction must agree with its base on every face after applying the
equivalence. On the total face the type and introduction expose the side,
and elimination applies the equivalence. Elsewhere elimination of an
introduction projects its base. An unknown face keeps the type neutral.

Agda and agx check the natural number example in `elab_test.ml` and reject
a base given by its successor. agx now reaches the strict sort in
`Cubical.Core.Primitives`. Transport and homogeneous composition along
Glue types remain open, including the last equation of the manual's
univalence example. [Timing control](../bench/history/2026_12_12_rewrite_proofs_and_imports/README.md#equivalences-and-glue)

The first run of the feature suite caught a wrong acceptance in ex27.
In an erased cubical consumer, check the three Glue primitives as erased
at the point of use, so a full cubical consumer of the same interface is
unaffected. Ex26 now accepts in erased position and ex27 fails at the
use of primGlue. Ex51 still rejects, with the result family of primPOr
retained in the diagnostic by decision 0673. The univalence cases stop
at the transport equation in ex17, including imports of that example.
