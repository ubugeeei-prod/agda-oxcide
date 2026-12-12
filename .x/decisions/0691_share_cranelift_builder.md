# Share the Cranelift builder across frontends

Publish the bounded I64 builder, verifier, CLIF writer and host object emitter
as `agx-cranelift` under `lib/cranelift/`. Their inputs are functions, blocks,
values and an entry. The public `Cranelift` module, command encoding and
`agx_entry` ABI carry over. The previous Dune name `agx-aot.cranelift`
redirects callers to the shared package. [Interface](../../lib/cranelift/cranelift.mli)

The Agda AOT library owns the translation from checked HIR and the CLI's
dump budget. The independent JIT consumes checked scalars directly. An Agda
frontend and a caller that builds CLIF directly can now use the same object
emitter. The builder's tests construct their own programs and compare the
verified text and linked results. The AOT suite exercises the checked-entry
boundary. [AOT adapter](../../agda-oxcide/aot/clif_dump.mli) · [Builder tests](../../lib/cranelift/cranelift_test.ml)

On Apple AArch64, the CLI emitted byte-identical CLIF and host objects before
and after the move for `6 * 7` and a two-clause Boolean selector. A standalone
Dune consumer with only `agx-cranelift` on its package path emitted an object
and dumped a function returning 42. A fresh JIT-only build passed its tests
with Cargo disabled.
