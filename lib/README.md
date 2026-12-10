# Workspace libraries

Language-independent libraries keep their implementation, interface, safe Agda
model, and tests together. Each package exposes a specific contract.

| Library | Responsibility | Public library |
| --- | --- | --- |
| `alloc` | Owned byte storage and generation-checked allocations | `agx-alloc` |
| `bitset` | Bounded sets of flags packed into machine words | `agx-bitset` |
| `diag` | Source ranges, diagnostics, and rendering | `agx-diag` |
| `hash` | Seeded native-word and borrowed byte-range hashing | `agx-hash` |
| `incremental` | Typed dependency queries and result backdating | `agx-incremental` |
| `inline_vec` | Inline short vectors with immutable spill | `agx-inline-vec` |
| `int_option` | Reserved-value integer options | `agx-int-option` |
| `json` | Bounded parsing and serialization | `agx-json` |
| `json_rpc` | Bounded Content-Length transport and envelopes | `agx-json-rpc` |
| `mixfix` | Operator names, fixities, and precedence-climbing resolution | `agx-mixfix` |
| `parallel` | Order-preserving map over domains for portable functions | `agx-parallel` |
| `sexp` | Bounded, non-recursive reading of S-expressions | `agx-sexp` |
| `size_change` | Size-change termination over caller-supplied call matrices | `agx-size-change` |
| `static_map` | Bounded perfect-hash construction and borrowed string lookup | `agx-static-map` |
| `text` | Validated UTF-8 values and borrowed views | `agx-text` |
| `text_build` | Reusable, bounded byte-string construction | `agx-text-build` |
| `text_index` | Bounded byte and UTF-16 position conversion | `agx-text-index` |
| `text_inline` | Inline byte strings with shared immutable spill | `agx-text-inline` |
| `text_intern` | Owner-scoped byte spellings and validated text identities | `agx-text-intern` |
| `text_scan` | Scalar and word-at-a-time byte search | `agx-text-scan` |
| `text_source` | Immutable byte snapshots and borrowed ranges | `agx-text-source` |
| `text_utf8` | Byte-level Unicode scalar decoding and encoding | `agx-text-utf8` |
| `tree` | Lossless green/red storage and structural queries | `agx-tree` |

Runtime libraries use the bundled OxCaml standard library and runtime. Interfaces
that cross domains carry the corresponding portability guarantees. The root
`dune-workspace` connects the packages. Tests and allocation checks stay beside
their implementation.

## Development libraries

| Library | Responsibility | Public library |
| --- | --- | --- |
| `bench` | Timing and allocation measurement | `agx-bench` |
| `cover` | OxCaml coverage regions, instrumentation, and reports | `agx-cover` |
| `exec` | Bounded process execution and temporary directories | `agx-exec` |
| `mirror` | Builds of rewritten sources in a copy of the working tree | `agx-mirror` |
| `mutate` | OxCaml mutation sites and source instrumentation | `agx-mutate` |
| `snap` | Byte-exact snapshot checks and review proposals | `agx-snap` |
| `test` | Named suites and assertions | `agx-test` |

The dependency audit keeps development libraries outside the runtime graph.
Project-specific entrypoints, workloads, and compatibility fixtures live under
`.x/`. [Development workspace](../.x/README.md)
