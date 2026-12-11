# UTF-16 range edits give the full-replacement text

An LSP client addresses an incremental change by line and UTF-16 column in
its own text. agx keeps UTF-8 bytes, converts both positions to byte
offsets through `Index` (or the bounded prefix scan for positions in the
first 4096 bytes), and splices the bytes with `Source.replace`. If a
conversion picked the wrong byte, the server's text would drift from the
client's without any error. This record proves for a model that it cannot,
and adds a randomized differential test of the native path.

## What is proved

[`sync.agda`](../../agda-oxcide/lsp/sync.agda) derives both views from one
list of scalars: a line feed, a carriage return, a scalar below U+10000
(one UTF-16 unit and an abstract UTF-8 spelling), or one above it (a
surrogate pair). `units` is the client's UTF-16 text and `encode` the
server's bytes. A line ends at LF, at a lone CR, or at CRLF, which ends one
line: after a CR, `ucr` and `scr` start the next line past a following LF.
`upos` resolves a position as a client does, clamping a column past the
line's end to just before its CR or LF; `spos` resolves it over scalars as
the server does and refuses a column between the two units of a pair.

- `position-agrees`: when the server finds scalar boundary `k`, the client's
  offset is `width k`, the UTF-16 length of the first `k` scalars, while the
  server's byte offset is `offset k`, their UTF-8 length.
- `position-refuses`: the server refuses only a missing line or a column
  whose unit offset is between a high and a low surrogate (`Split`).
- `splice-bytes` and `splice-units`: splicing bytes at the byte offsets, or
  units at the unit offsets, gives the encoding of the scalar splice.
- `server-encodes` and `client-agrees`: one edit keeps the server's bytes the
  UTF-8 of the client's units.
- `run-agrees` and `incremental-is-full`: after any sequence of edits the
  server accepts, each read against the previous result, the client's text
  transcodes to exactly the server's bytes, which is what a full-document
  replacement would carry. `transcode-units` shows that the client's text
  has no unpaired surrogate.

## What is tested

`sync_test.ml` ("sync differential") opens documents built from ASCII,
two-, three-, and four-byte scalars, LF, CRLF, lone CR, tabs, and comment
and string delimiters, then sends 1–4 messages of 1–5 changes each. A change
is a random range (some columns past the line's end) with random inserted
text, or occasionally a whole-text replacement. A reference written in the
test decodes UTF-8 with the standard library, splits lines at LF, CRLF, and
CR, counts UTF-16 units, clamps, and refuses a split pair. The test requires:

- an accepted batch leaves exactly the reference bytes;
- the edited document publishes the same diagnostics as a fresh document
  opened with the final text (the workspace's cached queries agree with a
  fresh check);
- a batch with a position inside a pair is refused and closes the document.

400 cases run on short documents, which resolve positions through the
prefix scan, and 120 with a 4,200-byte first line, which resolve through
the full index. At the commit that added the test, 1,057 batches were
accepted and 275 refused, all in agreement with the reference. No
divergence was found.

## Scope

The proof is a specification proof about a model. It covers LF, CR, and
CRLF line endings, split as the LSP specification and `index.agda` split
them; examples in `sync.agda` fix that CRLF ends one line, that a lone CR
ends a line, and that a column past a CRLF line's end stops before the CR.
A position between the CR and LF of a pair cannot be named, so no edit
splits one; an edit can still join a CR and an LF into a CRLF, and both
sides then re-split the spliced scalars. It assumes the server's decoding
of `encode cs` gives `cs`, and omits malformed bytes (the index counts each as one unit), reversed ranges,
budgets, versions, and the prefix scan. The test is executable conformance
evidence for `Sync.did_change`, `Index`, and `Source.replace` on generated
inputs; neither is a refinement proof.
