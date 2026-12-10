# OxCaml optimization experiments from published case studies

Use the [measured optimization guide](https://github.com/mizchi/skills/blob/main/oxcaml/references/oxcaml_performance.md)
for runnable examples and the [benchmark record](../bench/history/2026_12_11_oxcaml_article_checks/README.md)
for local results. The local runs use OxCaml `5.4.0-ox9` on macOS arm64.

| Source | Practice considered | Evidence and consequence |
| --- | --- | --- |
| [Elvers, MP3 optimization](https://www.tunbury.org/2026/02/11/ocaml-mp3/) | Profile and remove avoidable algorithmic work before attributing gains to compiler extensions. | Keep an idiomatic baseline and measure through the end-to-end caller. |
| [Madhavapeddy, HTTPz](https://anil.recoil.org/notes/oxcaml-httpz) | Pass offsets and lengths in a compact product and materialize bytes at the owner. | The existing source comparison avoids 64 heap bytes per 32-byte operation. Copying still belongs at a boundary that needs independent storage. |
| [Pianykh, simdjson-oxcaml](https://pianykh.com/blog/posts/2026-08-24-ocaml-workshop-json-parsing.html) | Compare borrowed and owned results separately. Verify scalar replacement and test warmed scratch. | The local span moved heap allocation onto the local stack while increasing per-process time. The product and scalarized paths removed more work. The pinned warmed `Dynarray` integer refill had no per-element heap delta. |
| [SWAR discussion](https://discuss.ocaml.org/t/learnings-from-benchmarking-oxcaml-flavoured-swar-memchr/18411) | Inspect generated code and test realistic match distributions. | Early matches favored the scalar scanner. Late matches and misses favored the current SWAR scanner on 1 KiB inputs. |
| [The Consensus, zero_alloc](https://theconsensus.dev/p/2026/06/27/the-feature-in-oxcaml-more-languages-should-steal.html) and [Jane Street, Flex Model](https://blog.janestreet.com/flex-model-an-event-driven-feature-engineering-system/) | Use compile-time allocation diagnostics to identify a checked kernel and account for setup separately. | The heap span and a wrapper around channel `input` fail strict checks. Preserve normal I/O and error handling at the executable root and check the in-memory consumer. |

These experiments provide kernel and steady-state evidence. Overall
throughput and production storage choices require representative
entry-point measurements. Keep syntax, ownership, and resource-limit
checks for any future layout change.
