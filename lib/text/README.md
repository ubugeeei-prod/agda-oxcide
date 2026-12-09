# Text primitives

Own text storage and operations in one package, with separate libraries so
clients declare only the capabilities they use. Immutable source snapshots and
borrowed slices preserve byte ownership across syntax and tooling.

`Text.t` guarantees immutable, well-formed UTF-8. Validation borrows existing
immutable storage; importing mutable bytes copies them first. Byte lengths,
scalar counts, and UTF-16 editor positions are distinct operations. Equality
preserves exact spelling without Unicode normalization. No grapheme or display
width is implied by a scalar count.

`Text.slice` borrows a scalar-aligned range without copying; its unboxed view
retains the parent. `detach` releases excess parent storage by copying only the
selected bytes. Scalar cursors and folds avoid intermediate lists and copied
suffixes. `Text.buffer` exposes only validated text and scalar appends, then
publishes independent immutable values within an explicit byte limit.

`Source.t` deliberately retains arbitrary bytes, including malformed UTF-8, for
lossless diagnostics. `Source.bytes` is an immutable byte view, not validated
Unicode. Raw `Build` and `Intern` operations retain their byte-oriented contracts;
`Intern.intern_text` accepts a validated view. Interning copies misses so a small
symbol cannot keep a large source alive. UTF-16 positions belong to `Index`.

Text can contain NUL. OS paths and arguments require their own boundary checks;
they are not implicitly Unicode text or C strings. These infrastructure types do
not redefine Agda's target-language `String` or `Char` semantics.

| Component | Responsibility | Public library |
| --- | --- | --- |
| `text` | Validated UTF-8 values, borrowed views, scalar traversal, typed construction | `agx-text` |
| `build` | Reusable, bounded byte-string construction | `agx-text.build` |
| `intern` | Owner-scoped exact byte spellings and validated text identities | `agx-text.intern` |
| `source` | Immutable snapshots and borrowed byte ranges | `agx-text.source` |
| `scan` | Scalar and SWAR byte search | `agx-text.scan` |
| `utf8` | Scalar decoding, encoding, and malformed-byte recovery | `agx-text.utf8` |
| `index` | Bounded byte/UTF-16 position conversion | `agx-text.index` |

Each component keeps its implementation, interface, model, tests, and focused
documentation together. The buffer in `build` is unrelated to native compilation;
`intern` stores canonical spellings and returns owner-checked dense symbols.

The design distinguishes bytes, scalars, ownership, and construction following
[this discussion of string design](https://zenn.dev/mod_poppo/articles/strings-for-new-language).
Native tests cover every Unicode scalar, malformed encodings, all slice
boundaries, parent retention, publication, quotas, and allocation-free reads.
The colocated model proves that texts form a monoid under append, that folds
traverse in order, that the one-byte boundary test accepts every cut between
scalars and rejects every cut inside one, and that a view of a view is a view
of the parent whose offsets add. It is a sequence model, not a refinement of
the native implementation.
