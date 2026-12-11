# Select the native output at dispatch

`run`, `build object`, and `build -o` use one path for checking the source,
resolving the top-level `main`, and lowering it. Each command selects the
result it needs and how to publish that result. Linking still goes through
the typed CLI I/O effect, and its failures still name the output path.

The source, checker, and lowering failures go through the same reporting
boundary for all three commands. The CLI tests exercise error status and
withholding output, as well as the successful scalar, object, and executable
paths. The colocated Agda specification models publication after successful
checking and lowering. A before-and-after comparison matched exit status,
stdout, and stderr for eleven scalar, object, CLIF, and rejection cases.
