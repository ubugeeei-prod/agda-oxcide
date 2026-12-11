# Pinned Agda fixture compatibility at 5babae4

The development checker completed all 2,919 checks at
`5babae40a1f0b395f04efd472a4e70fb9fff0a78` on 2026-12-11. It accepted
824 modules and returned 2,095 ordinary diagnostics. The incomplete count
was zero.

| Fixture | Accepted at f102778 | Accepted at 5babae4 | Total | Outcomes |
| --- | ---: | ---: | ---: | --- |
| Agda standard library | 694 | 708 | 1,187 | [JSON](standard_library.json) |
| Cubical | 1 | 1 | 1,091 | [JSON](cubical.json) |
| agda-categories | 115 | 115 | 502 | [JSON](agda_categories.json) |
| agda2hs libraries | 0 | 0 | 103 | [JSON](agda2hs.json) |
| Agda primitive modules | 0 | 0 | 36 | [JSON](agda.json) |
| Total | 810 | 824 | 2,919 | |

Every module accepted in the [complete f102778 run](../2026_12_11_fixture_compatibility_f102778/README.md)
retains exactly the same success output. The 14 new accepts are in the
standard library, including four Bytestring modules and five Word and Word64
modules. The [ordered comparison](comparison.json) records the paths and
distinguishes the 262 syntax diagnostics and 1,833 typing diagnostics from
incomplete checks.

The run used the pinned OxCaml `5.4.0-ox9`, Dune `3.22.2+ox`, and
three concurrent jobs on Apple Silicon macOS. Each process had a 30-second
deadline and a 65,536-byte budget per output stream. The [run metadata](results.json)
records the compiler revision, executable and manifest digests, fixture pins,
and arguments.

An independent source audit matched each of the 2,919 root and include
sources, totaling 15,078,495 bytes, to the Git blob at its pinned fixture
revision. The [source provenance](provenance.json) records per-fixture
byte totals and digests over the ordered input paths and bytes.

```sh
rtk proxy env DUNE_ROOT="$PWD" ./x corpus --jobs 3 --output .tools/corpus_5babae4_j3
```
