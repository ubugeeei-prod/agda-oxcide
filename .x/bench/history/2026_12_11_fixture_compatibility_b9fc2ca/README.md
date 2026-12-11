# Pinned Agda fixture compatibility at b9fc2ca

The development checker completed all 2,919 checks at
`b9fc2ca254f8da0326448701d7edcb8015989ec8` on 2026-12-11. It accepted
839 modules and returned 2,080 ordinary diagnostics. Every check completed.

| Fixture | Accepted at 5babae4 | Accepted at b9fc2ca | Total | Outcomes |
| --- | ---: | ---: | ---: | --- |
| Agda standard library | 708 | 721 | 1,187 | [JSON](standard_library.json) |
| Cubical | 1 | 1 | 1,091 | [JSON](cubical.json) |
| agda-categories | 115 | 117 | 502 | [JSON](agda_categories.json) |
| agda2hs libraries | 0 | 0 | 103 | [JSON](agda2hs.json) |
| Agda primitive modules | 0 | 0 | 36 | [JSON](agda.json) |
| Total | 824 | 839 | 2,919 | |

All 824 accepted modules from the [previous run](../2026_12_11_fixture_compatibility_5babae4/README.md)
retained the same exit status, stdout, and stderr. The additional 15 include
character, string, Word64, and list properties and the path category and
quiver paths in agda-categories. The [ordered comparison](comparison.json)
records every new acceptance and distinguishes the 262 syntax diagnostics
and 1,818 typing diagnostics.

The run used pinned OxCaml `5.4.0-ox9` and Dune `3.22.2+ox` in a clean
detached checkout on Apple Silicon macOS. It kept three concurrent jobs with
a 30-second deadline and a 65,536-byte budget per output stream. The
[run metadata](results.json) records the compiler revision, fixture pins,
arguments, executable digest, and manifest digest.

```sh
./x corpus --jobs 3 --output .tools/corpus_b9fc2ca
```
