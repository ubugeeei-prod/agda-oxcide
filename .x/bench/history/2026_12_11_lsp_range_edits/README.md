# LSP full and range editing

Compare release builds at `1091ea4` and `7c2977e` on an Apple M5 with
macOS 26.6.2, OxCaml 5.4.0+ox and Dune 3.22.2. Each of six paired rounds
runs four fresh LSP sessions, reversing their order on alternating rounds.
Every session discards ten warmup exchanges and records 80 measured exchanges.
The client validates the diagnostics and document version on each exchange.

| Workload | Median (ms) | p95 (ms) | Median request bytes | Median response bytes |
| --- | ---: | ---: | ---: | ---: |
| Byte-identical full update, parent | 0.156 | 0.221 | 262,390 | 217 |
| Byte-identical full update, candidate | 0.156 | 0.217 | 262,390 | 217 |
| Full update toggling a comment character, candidate | 0.177 | 0.203 | 262,390 | 217 |
| Range update toggling the same character, candidate | 0.045 | 0.068 | 314 | 217 |

The changed-source pair starts from the same 256 KiB document and toggles the
first character of a comment near its start. The range resolves inside the
bounded prefix scan. These measurements describe that path. Ranges beyond the
prefix use the ordinary position index. The full-update controls show the timing variation across versions. [Raw samples](samples.csv)

Binary SHA-256 before
`1768bbc754af8b4e17ae12a23f631e8fbccc7b490ebc59ace7040d24a041241a`.
Binary SHA-256 after
`1ab420e1dd5381a035cac1ee80a6086a4c6fdff9ae1b9fbf5a33e0fe53cf64f0`.
