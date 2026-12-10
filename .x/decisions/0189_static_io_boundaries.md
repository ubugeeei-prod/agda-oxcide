# 0189: Verify framing ownership and callback lifetime

`./x check` uses the existing OxCaml AST audit for process I/O. The audit
also keeps `Json_rpc.read_length` and `Json_rpc.frame_header` at the
executable root. Production modules outside the root use qualified JSON-RPC
data helpers, so an open or module alias cannot bring framing into scope
implicitly.

Elaboration, LSP, and workspace have named retained state types. The audit
walks their declarations, following local aliases and nested types to
reject callable fields or a named loader, reader, or console. This checks
visible declarations. External abstract types retain their own contracts.
Both the loader and proof solver live in the current elaboration hooks
during checking.

`Lsp.run` takes its transport callbacks in mode `local`, and the type
checker rejects a callback escaping into global storage. In an isolated
build, adding `saved_sender := send` to the real LSP driver produced a
locality error. The verifier tests separately cover framing references,
module aliases, and callbacks held directly or through a local type alias.

[Paired process measurements](../bench/history/2026_12_10_io_boundary_checks/README.md)
compare import-heavy checking, proof search, and LSP synchronization.
