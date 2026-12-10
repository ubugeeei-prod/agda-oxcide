# OxCaml cheat sheet and pin-specific probes

Use the [cheat sheet](../../AGENTS.md#oxcaml-cheat-sheet) during implementation
and the [OxCaml skill reference](https://github.com/mizchi/skills/blob/main/oxcaml/references/oxcaml.md)
for examples and diagnostics. The current compiler pin is `5b5f19c`
(`5.4.0-ox9`, reported as `5.4.0+ox` by `ocamlopt`). These probes ran on
macOS arm64 with the workspace switch.

| Feature | Observed on the pin | Application |
| --- | --- | --- |
| `zero_alloc` | A strict probe returning a new boxed pair fails the native allocation check. A strict probe consuming locally allocated scratch passes. | Use the existing JSON scan contracts and the checked [UTF-8 decoder](../../lib/text_utf8/utf8.mli) as examples. |
| `borrow_` | A temporary local alias of a fresh unique record can be read before the owner is passed on uniquely. Reusing the owner during the borrow is rejected. `Bytes.of_string` has an aliased result on this pin. | Keep using `@ local` for scoped callbacks. Try `borrow_` when a component can establish unique ownership at construction and needs it for a later handoff. |
| `stack_` and regions | Returning a pair allocated in the callee's region is rejected. Building it under `exclave_` and consuming it in the caller passes. | The JSON reader now lives only for `parse`. The immutable source crosses the cursor boundary through its `@@ global` field. Pass the cursor explicitly and keep recursive dispatch free of a per-parse closure. |
| Capsules | The bundled Stdlib rejects `Capsule.create ()` with `Unbound module Capsule`. | Keep state owned per worker in [`Parallel.map_with`](../../lib/parallel/parallel.mli). Consider the Capsule API when evaluating genuine shared mutable state under a compatible dependency policy. |
| SIMD | An `int64x2#` kernel using `caml_neon_int64x2_add` emitted `add V0.2D, V0.2D, V1.2D`. The native probe asserted both results from `(20, 11) + (22, 9)`. The macOS link needed trap stubs for the referenced builtin symbols. | The [byte scanner](../../lib/text_scan/README.md) has a scalar oracle and a SWAR implementation. A production vector kernel needs bounded loads, a scalar tail, target-specific builds, and a benchmark through its caller. |

The [official documentation](https://oxcaml.org/documentation/simd/intro/)
describes the amd64 library route. The [pinned ARM64 intrinsic tests](https://github.com/oxcaml/oxcaml/blob/5b5f19c242ee617ba50e88a43d89fb45afb744bd/oxcaml/tests/simd/arm64/builtins.ml)
are the source for the native NEON probe. This verifies a particular intrinsic
and target. The backend matrix and a production SIMD byte scanner remain open.

The [JSON cursor measurements](../bench/history/2026_12_11_local_json_cursor/README.md)
record the heap improvement and the native LSP control. The parser still owns
result construction, malformed-input offsets, and its original resource bounds.
