# 0184: Keep production I/O at the executable root

`agx.ml` owns process resources and supplies their implementations to
`Cli_io.handle`. `cli_io.ml` defines the typed requests and installs the
handler. Commands use those requests, and parallel checking receives the
same portable reader explicitly. Expected command failures keep the
`Result` pipeline from [0183](0183_cli_result_pipeline.md).

The LSP loop now runs at the root. It reads a bounded header through
`Json_rpc.read_length`, reads exactly the advertised bytes, passes the body
to `Lsp.receive`, and writes the encoded replies. `Lsp` has a message API
and `Json_rpc` has header operations over values and a byte callback.
`Tree.iter_tokens` replaces channel writes with ordered source slices.
Interning accepts a seed as data and the executable supplies the seed for
its workspace.

`./x check` parses production OCaml implementations and signatures with
the pinned compiler parser. It checks known process APIs, channel types,
aliases and opens of host modules, effect declarations and foreign
primitives. It permits the existing memory and array intrinsics and the
specific Cranelift bridge. Development-only libraries and tests are outside
this production audit. The rule detects source-level uses of these APIs.
It provides no whole-program purity proof.

The verifier tests reject forbidden calls, aliases, channel types, and
effect declarations with a source location. Native CLI tests cover
successful LSP framing, recovery after malformed JSON, and a truncated
frame body. Tree tests check exact slice order including trivia and UTF-8.

Compared with `ca3dda2`, ten LSP sessions returned byte-identical streams and
exit statuses. A piped session with 1,000 requests also produced identical
output. On macOS arm64, 20 paired native runs had median process wall times
of 4.80 ms before and 4.81 ms after the change (ranges 4.58–5.07 ms and
4.67–5.01 ms).
