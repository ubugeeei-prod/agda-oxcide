# Linting service

Read the same lossless tokens and formatting edits as other services. Initial
rules report trailing ASCII whitespace, missing final newline, and visible goals.
Style diagnostics carry the format's exact fix; goals never receive an
unchecked automatic proof. Comments and literal contents are opaque.

Keep diagnostics in source order and bound retained messages. The total count
still marks input dirty when messages are truncated, including a zero-message
budget. The safe model proves that reported ranges are in source order,
disjoint, and inside the source, that every one covers a byte except the missing
final line end, which is the empty range at the end and reported last, that
retained plus omitted diagnostics equal the total, and that an issue keeps the
report dirty under every budget including zero. It does not refine the scanner
or implement future semantic lint rules.
