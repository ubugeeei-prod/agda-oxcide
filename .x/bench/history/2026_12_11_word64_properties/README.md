# Word64 properties compatibility

The pinned standard-library paths were checked with OxCaml release
builds from baseline `5788934` and the Word64 properties implementation.
Both builds used the same include directory and compact diagnostics.
`Data.Word64.agda` also checked with pinned Agda 2.8.0.

| Root | Baseline | Implemented |
| --- | --- | --- |
| `Data.Word64.Base` | 4 definitions | 4 definitions |
| `Data.Word64` | Missing Word properties | 0 own definitions |
| `Data.Word64.Properties` | Missing Word properties | 17 definitions |
| `Data.Word64.Instances` | Missing Word properties | 1 definition |
| `Data.Word.Properties` | Missing Word properties | 0 own definitions |
| `Reflection.AST.Name` | Missing Word properties | Missing reflection builtin |
| `Reflection.AST.Literal` | Missing Char properties | Missing Char properties |
| `Data.Float.Properties` | Unsupported renaming fixity | Unsupported renaming fixity |

Two already-accepted controls used five alternating pairs of fresh CLI
processes on Apple AArch64. Each run had successful status and exactly
the same stdout for its input across both builds.

| Workload | Definitions | Median instructions, base → new | Median peak RSS bytes, base → new |
| --- | ---: | ---: | ---: |
| `Data.Word64.Base` | 4 | 213,253,858 → 213,174,755 | 20,529,152 → 20,447,232 |
| `Data.Nat.Base` | 77 | 213,246,227 → 211,280,654 | 20,480,000 → 20,480,000 |

[Raw replay](replay.csv) · [Process counters](counters.csv)
