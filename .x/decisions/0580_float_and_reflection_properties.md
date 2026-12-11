# Embed the Float and Reflection property modules

The standard library's `Data.Float.Properties` and `Reflection.AST.Name`,
and every module that imports them, stopped at "module not found" for
`Agda.Builtin.Float.Properties` and `Agda.Builtin.Reflection.Properties`.

## Decision

agx embeds both modules as Agda 2.8.0 ships them. They declare three
primitives: `primFloatToWord64Injective`, `primMetaToNatInjective`, and
`primQNameToWord64sInjective`. They are checked like the word, character,
and string injectivity primitives of
[`0517_reflection_builtins_and_name_literals`](0517_reflection_builtins_and_name_literals.md).
The primitive's type must be the injectivity of the conversion that
`Agda.Builtin.Float` or `Agda.Builtin.Reflection` declares, which the
declaration of that conversion registers by its name. Applied to `refl`,
each one reduces to `refl`. Applied to any other proof, it is stuck, as in
Agda. agx does not compute the conversions themselves, so two different
floats, metavariables, or names never yield a proof to apply it to.

## Evidence

Pinned Agda 2.8.0 accepts the module in `pragmas_test.ml` that uses the
three primitives, including the reduction of `primQNameToWord64sInjective`
on `refl`. agx now checks `Reflection.AST.Name` and `Data.Float.Properties`
of the standard library.
