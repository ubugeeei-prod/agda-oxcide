# Erase equality at matching endpoints

Embed `Agda.Builtin.Equality.Erase` with the pinned module's options
and import of `Agda.Builtin.Equality`. Check the primitive's dependent type
against the registered equality type and constructor. Enable it in with-K
code. Safe without-K modules reject the import through the existing option
checks.

At full application, compare the endpoints by structural equality of their
normal forms, as Agda 2.8.0 does. This decision is independent of the input
proof and uses no type-directed eta expansion. A successful comparison
returns `refl`. An unequal comparison keeps the original application and
can resume when a recorded blocker is resolved. Charge quotation for the
values, projections, and literal bytes it reads, and enforce the evaluator
depth limit while traversing application spines.

Pinned Agda and agx agree on the arithmetic endpoint example and the
example with distinct endpoints. Native tests also exercise a nested
endpoint metavariable, step exhaustion, the dependent type check, and the
safe import restriction. The colocated `EraseEquality` model proves the
two outcomes from the comparison's evidence.

Three modules from the pinned standard library now check with exit status
zero after previously reporting a missing module:
`Data.Nat.DivMod.WithK`, `Data.Nat.WithK`, and
`Relation.Binary.PropositionalEquality.WithK`.

[Agda 2.8.0 primitive definition](https://github.com/agda/agda/blob/3d04bacca842729f9c0869b9287256321b5f450f/src/full/Agda/TypeChecking/Primitive.hs#L540-L577)
