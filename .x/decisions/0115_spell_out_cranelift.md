# 0115: name the backend after Cranelift

Use `Cranelift` for the OxCaml module and `agx-native.cranelift` for its library.
Align the implementation, interface, Agda specification, native tests, C stub,
and foreign symbols with that spelling. The abbreviated name `Clif` obscured
what the component does; the owner requested a clearer name.

The Rust crate and static archive already use `agx-cranelift` and
`agx_cranelift`. This change aligns the rest of the boundary without changing
the command ABI, ownership, or generated code. Validate both languages, the
safe specification, native execution, and independent object linking after
the rename.
