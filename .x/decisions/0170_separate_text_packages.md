# Give independent text primitives their own packages

Use `lib/text` for `Text`. Give the six supporting libraries sibling directories
`text_build`, `text_index`, `text_intern`, `text_scan`, `text_source`, and
`text_utf8` with matching `agx-text-*` package names. Each package carries its own
MIT license installation, test suite, and colocated safe model. Call sites keep
the short module names `Build`, `Index`, `Intern`, `Scan`, `Source`, and `Utf8`.

`Text` owns validated text and borrowed views. It uses `Build` for byte-string
construction and `Utf8` for scalar encoding. `Index` combines immutable `Source`
snapshots with `Utf8` to convert positions. `Intern` accepts raw source bytes and
validated text views. `Scan` searches byte ranges independently.

Keep previous benchmark reports at their original paths and revisions. Package
relocation preserves the OCaml modules, native algorithms, and models.
