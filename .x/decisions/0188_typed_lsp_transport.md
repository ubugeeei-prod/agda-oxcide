# 0188: Decode LSP inputs before applying them

`agx.ml` owns framing and the process handles. It supplies complete message
bodies and a reply sink to `Lsp.run`. The session loop can also run entirely
over in-memory callbacks. It stops reading after exit and reports EOF
without exit as an unsuccessful shutdown.
The parsed and raw input entrypoints also stop at the exited phase. A repeated
exit or malformed body cannot change the recorded status or send a reply. The
session test checks both entrypoints and verifies that restarting the driver on
an exited session calls neither transport callback.

Recognized methods become a variant before dispatch. Method parameters are
decoded into their existing object fields without allocating another JSON
object. Field lookup preserves duplicate detection and its work bound.
Document opening and proof action selection produce typed inputs for the
operation. Change processing decodes the version before interpreting the
change payload, because stale updates must leave the open document alone.
Malformed current updates still close it and request resynchronization.

Thirteen LSP sessions produced identical exit statuses and streams before
and after. The in-memory driver test exercises malformed JSON, a Unicode
identifier, shutdown, and stopping before reading the next frame.
Performance samples are retained in
[typed boundary benchmarks](../bench/history/2026_12_10_typed_io_boundaries/README.md).
