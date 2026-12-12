# Shared syntax infrastructure

Own language-specific lexing, parsing, layout, and lossless syntax views here.
Checking, proof assistance, formatting, linting, language-server features, and
native compilation consume this shared layer. Depend on language-independent
data structures under `lib/`; do not depend on a native backend.

| Component | Responsibility | Public library |
| --- | --- | --- |
| [`lex`](lex/README.md) | Lossless tokens, source positions, lexical diagnostics | `agx-syntax.lex` |
| [`parse`](parse/README.md) | Layout-aware concrete Agda syntax over token intervals | `agx-syntax.parse` |
| [`dump`](dump/README.md) | The human-readable lossless token and concrete-syntax dump | `agx-syntax.dump` |
| [`agda_lib`](agda_lib/README.md) | `.agda-lib` files and the library that owns a module | `agx-syntax.agda_lib` |

Semantic infrastructure belongs in the adjacent `semantics/`; tooling libraries
consume both layers. The executable lives in the adjacent `bin/`; development
orchestration lives in the workspace's `.x/`. Add packages when implemented,
without empty placeholders.
Keep implementations, interfaces, specifications, tests, and local documentation
together. Incomplete syntax remains useful to tools and never counts as a
successful type check.
