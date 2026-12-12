# Delay equality erasure until eta contraction

Agda 2.8.0 compares the untyped normal forms of the endpoints of
`primEraseEquality`. Its elaboration can contract a lambda before the
primitive runs. In this example the left endpoint becomes `_+_ 0`, whose
normal form is distinct from the identity lambda. Agda rejects the final
`refl` with `UnequalTerms`.

The initial implementation at `edbad89a` normalized both lambda bodies to
the bound variable and accepted the file. That change also let three pinned
standard library modules check. Restore the previous builtin behavior until
the endpoint representation preserves the distinction above. The owned
feature suite gates future changes on the rejected example.

[Regression fixture](../fixtures/owned/features/ch19_built_ins/ex43_reject_erase_equality_function_eta.agda)

[Upstream eta contraction](https://github.com/agda/agda/blob/3d04bacca842729f9c0869b9287256321b5f450f/src/full/Agda/TypeChecking/EtaContract.hs#L54-L119)
