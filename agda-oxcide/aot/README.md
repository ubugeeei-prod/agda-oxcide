# Ahead-of-time compilation

`agx build object` emits a host object exporting `agx_entry`, a zero-argument
function that returns an I64. `agx build -o OUTPUT` links that object with the
CLI's C wrapper. `agx dump clif` prints the verified Cranelift function.
The [JIT](../jit/README.md) consumes the same checked entries.

[Scalar](../semantics/scalar/scalar.mli) checks builtin identity, constructor
layouts, case trees, references, visit limits and every natural intermediate.
The AOT emitter turns accepted operations into I64 instructions, forward
branches and merge blocks. It bounds each CLI entry to 8,192 builder words.
[Lowering model](lower.agda) · [Admission and bounds](../semantics/scalar/scalar.ml)

OxCaml builds one command buffer per module. The C bridge copies it before
releasing the domain lock. Rust constructs CLIF in memory, verifies it, and
writes the object or dump. Cargo locks the five direct Cranelift dependencies
at 0.134.0. [Source notices](cranelift/notices.md)

The tests link and execute emitted objects. The differential suite groups
functions in host objects and compares each machine result with the independent
JIT and its checked Agda witness. Apple AArch64 and System V CLIF snapshots
also cover branch arguments, direct calls and nested selectors.
