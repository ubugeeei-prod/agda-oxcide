# Shared syntax infrastructure

Own language-specific lexing, parsing, layout, and lossless syntax views here.
Checking, proof assistance, formatting, linting, language-server features, and
native compilation consume this shared layer. Depend on language-independent
data structures under `lib/`; do not depend on a native backend.

| Component | Responsibility | Public library |
| --- | --- | --- |
| `lex` | Lossless tokens, source positions, lexical diagnostics | `agx-syntax.lex` |
| `lossless` | Source-owned grammatical views for dependent functions | `agx-syntax.lossless` |

Semantic infrastructure belongs in `semantics/`; reusable workflows live in
their own root directories, with the executable in `cli/` and developer
orchestration in `tools/`. Add packages when implemented, without empty placeholders.
Keep implementations, interfaces, specifications, tests, and local documentation
together. Incomplete syntax remains useful to tools and never counts as a
successful type check.
