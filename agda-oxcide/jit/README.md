# Just-in-time execution

`agx run FILE` selects the checked module's closed builtin Bool or Nat entry.
All inputs in the supported fragment are known. Applying a Boolean selector
chooses its result, and each natural operation has an exact bounded magnitude.
The JIT specializes the entry to one scalar return. It emits no runtime
arithmetic or branch for these reductions.

[Scalar](../semantics/scalar/scalar.mli) checks the same HIR as the
[AOT compiler](../aot/README.md). Both arms of a Boolean split count towards
the 256 visits and must be representable. An overflowing natural intermediate
is refused even if later arithmetic would discard it.

The C stub accepts a scalar and writes a fixed constant-return function into a
private writable mapping. It changes the mapping to executable, synchronizes
the instruction cache, calls the zero-argument entry, then releases it. Only the
return template depends on the host ISA (AArch64 or x86-64). All reduction
rules live in OxCaml. Each invocation owns its mapping.

Build `@agda-oxcide/jit/runtest` with Dune to run the checked enumeration
without Rust or Cargo. The AOT tests also compare the JIT results with linked
objects. [Semantic model](jit.agda) · [JIT entry point](jit.mli)
