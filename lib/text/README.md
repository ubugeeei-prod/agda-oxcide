# Text primitives

Own text storage and operations in one package, with separate libraries so
clients declare only the capabilities they use. Immutable source snapshots and
borrowed slices preserve byte ownership across syntax and tooling.

| Component | Responsibility | Public library |
| --- | --- | --- |
| `build` | Reusable, bounded byte-string construction | `agx-text.build` |
| `intern` | Owner-scoped canonical text identities | `agx-text.intern` |
| `source` | Immutable snapshots and borrowed byte ranges | `agx-text.source` |
| `scan` | Scalar and SWAR byte search | `agx-text.scan` |
| `utf8` | Scalar decoding, encoding, and malformed-byte recovery | `agx-text.utf8` |
| `index` | Bounded byte/UTF-16 position conversion | `agx-text.index` |

Each component keeps its implementation, interface, model, tests, and focused
documentation together. The buffer in `build` is unrelated to native compilation;
`intern` stores canonical spellings and returns owner-checked dense symbols.
