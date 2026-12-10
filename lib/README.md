# Workspace libraries

Language-independent libraries keep their implementation, interface, safe Agda
model, and tests together. Each package exposes a specific contract.

| Library | Responsibility | Public library |
| --- | --- | --- |
| `alloc` | Owned byte storage and generation-checked allocations | `agx-alloc` |
| `build` | Reusable, bounded byte-string construction | `agx-build` |
| `diag` | Source ranges, diagnostics, and rendering | `agx-diag` |
| `incremental` | Typed dependency queries and result backdating | `agx-incremental` |
| `index` | Bounded byte and UTF-16 position conversion | `agx-index` |
| `intern` | Owner-scoped byte spellings and validated text identities | `agx-intern` |
| `json` | Bounded parsing and serialization | `agx-json` |
| `json_rpc` | Bounded Content-Length transport and envelopes | `agx-json-rpc` |
| `mixfix` | Operator names, fixities, and precedence-climbing resolution | `agx-mixfix` |
| `parallel` | Order-preserving map over domains for portable functions | `agx-parallel` |
| `scan` | Scalar and word-at-a-time byte search | `agx-scan` |
| `sexp` | Bounded, non-recursive reading of S-expressions | `agx-sexp` |
| `size_change` | Size-change termination over caller-supplied call matrices | `agx-size-change` |
| `source` | Immutable byte snapshots and borrowed ranges | `agx-source` |
| `text` | Validated UTF-8 values and borrowed views | `agx-text` |
| `tree` | Lossless green/red storage and structural queries | `agx-tree` |
| `utf8` | Byte-level Unicode scalar decoding and encoding | `agx-utf8` |

Runtime libraries use the bundled OxCaml standard library and runtime. Interfaces
that cross domains carry the corresponding portability guarantees. The root
`dune-workspace` connects the packages. Tests and allocation checks stay beside
their implementation.

## Development libraries

| Library | Responsibility | Public library |
| --- | --- | --- |
| `bench` | Timing and allocation measurement | `agx-bench` |
| `exec` | Bounded process execution and temporary directories | `agx-exec` |
| `mutate` | OxCaml mutation sites and source instrumentation | `agx-mutate` |
| `test` | Named suites and assertions | `agx-test` |

The dependency audit keeps development libraries outside the runtime graph.
Project-specific entrypoints, workloads, and compatibility fixtures live under
`.x/`. [Development workspace](../.x/README.md)
