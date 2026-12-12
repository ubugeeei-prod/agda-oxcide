# Cranelift builder

`agx-cranelift` exposes the `Cranelift` module to native OxCaml callers.
Create a module, declare functions and blocks, then append I64 instructions.
Terminate each block and select a zero-argument entry function.
`Cranelift.dump` returns verified CLIF text and `Cranelift.object_code`
returns host object bytes exporting `agx_entry`. [Builder interface](cranelift.mli)

The builder records a bounded command buffer. The C stub copies the buffer
before releasing the domain lock. The Rust bridge builds and verifies each
function through Cranelift's in-memory API. Cargo pins the five direct
Cranelift crates to 0.134.0. [Cargo manifest](Cargo.toml) · [Third-party notices](notices.md)

The Agda model covers buffer reservation, branching and bounded dump
publication. The native suite builds functions directly, checks CLIF snapshots
and links and executes the emitted objects. [Model](cranelift.agda) · [Tests](cranelift_test.ml)
