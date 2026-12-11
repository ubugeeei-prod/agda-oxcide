# JSON-RPC transport

Read Content-Length frame headers through a caller-supplied byte reader and
format them for writing; the caller owns the channels. Lengths count UTF-8
bytes. Headers, fields, and bodies have explicit caps;
duplicate lengths, unsupported character encodings, overflow, bare line endings,
and truncated frames fail. A malformed frame ends the transport rather than
guessing the next boundary.

Envelope helpers decode one request, distinguish notifications by an absent ID,
and retain exact numeric ID lexemes. Constructors build responses, errors,
outgoing calls, and notifications. They do not dispatch batch calls or
interpret response messages. JSON parsing is owned by `lib/json`; no third-party
runtime package is involved.

The safe model proves that reading inverts writing a frame, that a body that
is returned has exactly the declared length and is followed by the rest of the
stream, that a short stream is reported as broken and never as the end, and
that concatenated frames split in exactly one way. It models bytes after the
header has been parsed.
