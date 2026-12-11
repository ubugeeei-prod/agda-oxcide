# Line table split

`Index.create` walks the source twice. The first walk counts line
endings to size `starts` and `ends`; the second fills them, decoding
scalars between endings. CR followed by LF is one ending, and a lone CR
or LF is one ending.

The colocated specification in
[`index.agda`](../../lib/text_index/index.agda) now models the line table
over LF, CR, and other bytes and proves:

- `split-count`: the split has exactly as many lines as the counting
  walk reports, so the second walk's writes stay inside the arrays.
- `split-lossless`: the bodies and their endings spell the source.
- `split-plain`: no body contains an LF or CR.
- `split-closed`: every line but the last ends with a real ending.

This is a specification proof about the model. It does not cover the
native scalar decoding between endings, which relies on UTF-8 sequences
never containing ASCII bytes, the binary search over `starts`, resource
limits, or machine integers. The executable conformance test "should
split every short LF, CR, and other source like the model" compares
`Index.lines`, `Index.byte_offset`, and `Index.position` at every model
line start for all 1,093 sources of up to six bytes over LF, CR, and
`a`.
