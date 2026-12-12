# Pinned Agda fixture compatibility at fd308c15

The 2026-12-12 collection at `fd308c15581be6f2aac4059d6d61febf14b347dc`
attempted all 2,919 pinned modules. agx accepted 1,537 and rejected 1,264
with ordinary diagnostics. The collector exited 1 for 118 incomplete
checks. There were zero internal, I/O, process, and output-limit failures.

| Fixture | Accepted at dd5fbe1 | Accepted at fd308c15 | Rejected | Incomplete | Total | Outcomes |
| --- | ---: | ---: | ---: | ---: | ---: | --- |
| Agda standard library | 777 | 1,074 | 113 | 0 | 1,187 | [JSON](standard_library.json) |
| Cubical | 1 | 1 | 1,090 | 0 | 1,091 | [JSON](cubical.json) |
| agda-categories | 148 | 440 | 18 | 44 | 502 | [JSON](agda_categories.json) |
| agda2hs | 0 | 14 | 15 | 74 | 103 | [JSON](agda2hs.json) |
| Agda primitive modules | 0 | 8 | 28 | 0 | 36 | [JSON](agda.json) |
| Total | 926 | 1,537 | 1,264 | 118 | 2,919 | |

Comparing outcomes by pinned file path with the
[dd5fbe1 run](../2026_12_11_fixture_compatibility_dd5fbe1/README.md)
shows that all 926 previously accepted modules still check. Another 611
modules changed from rejection to acceptance. All 118 incomplete checks
had been rejected in the older run.

Forty agda-categories checks reached the elapsed deadline and four hit
the checker work budget. All 74 incomplete agda2hs checks reported
`literal is outside the supported range`. Its `Haskell.Prim.Int` and
`Haskell.Prim.Word` include the natural number `18446744073709551616`.
The [standard-library rerun](../2026_12_12_size_context_defaults/README.md)
also measured 1,074 acceptances and zero incomplete checks on macOS.

The collection ran with the hydrated development checker on a
[Blacksmith Testbox](https://github.com/ubugeeei-prod/agda-oxcide/actions/runs/48910825067)
with 32 AMD EPYC vCPUs, 113 GiB RAM, and Linux 6.6.141 x86-64. It used
OxCaml 5.4.0-ox9, 20 concurrent jobs, a 30-second deadline per source,
and a 65,536-byte capture limit per stream. The fixture revisions,
arguments, and checker digest are in [results.json](results.json).

```sh
./x corpus --jobs 20 --output .tools/corpus_fd308c15
```
