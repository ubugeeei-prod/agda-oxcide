# Workspace libraries

Language-independent libraries own their implementation, interface, safe Agda
model, and tests. Related text primitives share the `agx-text` package.

| Library | Responsibility | Public library |
| --- | --- | --- |
| `alloc` | Owned byte storage and generation-checked allocations | `agx-alloc` |
| `incremental` | Typed dependency queries and result backdating | `agx-incremental` |
| `json` | Bounded parsing and serialization | `agx-json` |
| `json_rpc` | Bounded Content-Length transport and envelopes | `agx-json-rpc` |
| `mixfix` | Operator names, fixities, and precedence-climbing resolution | `agx-mixfix` |
| `parallel` | Order-preserving map over domains for portable functions | `agx-parallel` |
| `sexp` | Bounded, non-recursive reading of S-expressions | `agx-sexp` |
| `size_change` | Size-change termination over caller-supplied call matrices | `agx-size-change` |
| `text` | Storage, construction, interning, scanning, UTF-8, positions | `agx-text.*` |
| `tree` | Lossless green/red storage and structural queries | `agx-tree` |

All libraries use the bundled OxCaml standard library and runtime, with no
third-party OCaml dependencies. Their interfaces are declared portable, so the
compiler checks that none of them keeps mutable state shared between domains. The root `dune-workspace` connects the packages.
Tests, including allocation checks, stay beside their implementation. Shared
compatibility fixtures and developer orchestration belong in `.x/`. These generic
libraries never depend on the Agda-specific implementation in `agda-oxcide/`.
