# Settle inferred sorts before reading back a generated field

When the expected type of a projection determines the type argument of
a quoted polymorphic function, its universe can remain unknown until
the type solution is checked against its sort. Settle those obligations
before the existing retry in the original context. Keep the checks for
representability and re-elaborate the reflected term. An unresolved
universe still prevents replay.

Agda 2.8.0 and agx both accept a generated endomorphism specializing
identity to naturals, compute four at four, and reject a field whose
codomain is unit instead. The pinned FunExtEquiv checks 50 definitions.
[Measurements](../bench/history/2026_12_12_rewrite_proofs_and_imports/README.md#quoted-function-universes)
