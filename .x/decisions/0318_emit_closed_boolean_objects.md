# Emit host objects for checked Boolean computations

The bounded Boolean lowerer now hands the same in-memory native function to
Cranelift's verified object path. The host object exports `agx_entry` with
the same zero-argument I64 signature as the JIT entry. Lowering continues to
require the checked, closed subset described in decision 0317.

The native conformance test links an independent C caller with each emitted
object and executes it. The two calls return zero and one, matching the
alias and nested-selector equalities in the checked Agda fixture. The safe
model also proves by induction that evaluation of modeled nested selectors
preserves the Boolean encoding. This models the stated expressions and
representation. The linked-executable tests exercise the implementation,
including object emission, linking, and calling convention.
[Native adapter](../../agda-oxcide/native/README.md)
