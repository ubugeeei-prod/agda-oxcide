# Give independent text primitives their own packages

Expose `build`, `index`, `intern`, `scan`, `source`, `text`, and `utf8` as sibling
libraries under `lib/`. Each package carries its own MIT license installation,
test suite, and colocated safe model. A client declares the capabilities it uses.

`Text` owns validated text and borrowed views. It uses `Build` for byte-string
construction and `Utf8` for scalar encoding. `Index` combines immutable `Source`
snapshots with `Utf8` to convert positions. `Intern` accepts raw source bytes and
validated text views. `Scan` searches byte ranges independently.

Keep previous benchmark reports at their original paths and revisions. Package
relocation preserves the OCaml modules, native algorithms, and models.
