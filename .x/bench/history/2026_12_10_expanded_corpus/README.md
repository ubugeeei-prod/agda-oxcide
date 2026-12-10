# Pinned compatibility corpus

The native snapshot checks each tracked `.agda` file inside the manifest's
coverage roots. Each file runs in a fresh process. Eight processes run at a
time, with a 30-second limit and 64 KiB per output stream. The
[summary](results.json) records the exact executable, arguments, root paths,
fixture revisions, and count by outcome. Use those arguments with the
corresponding file path to reproduce an individual outcome.

| Fixture | Revision | Accepted | Total | Outcomes |
| --- | --- | ---: | ---: | --- |
| Agda standard library | v2.4 | 172 | 1,187 | [JSON](standard_library.json) |
| Cubical | v0.9 | 1 | 1,091 | [JSON](cubical.json) |
| agda-categories | v0.3.0 | 1 | 502 | [JSON](agda_categories.json) |
| agda2hs base and containers | v1.4 | 0 | 103 | [JSON](agda2hs.json) |
| Agda primitive modules | v2.8.0 | 0 | 36 | [JSON](agda.json) |
| Total | | 174 | 2,919 | |

Every other module returned a checker diagnostic. The snapshot had zero
resource, I/O, internal, timeout, output-limit, or process failures. These
counts describe current source acceptance. They do not establish equivalence
with upstream or exercise Haskell generation. The upstream oracle is a distinct
smoke gate with selected entrypoints and fixture-specific options.
