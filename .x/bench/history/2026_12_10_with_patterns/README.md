# With patterns and typed conversion compatibility

Build and verify clean revision `d184d9c` with `./x check`. Run the compiled
corpus tool on that development build.

```sh
_build/default/.x/bench/bench.exe corpus _build/default/agda-oxcide/bin/agx.exe \
  --jobs 8 --output .tools/with_corpus
```

The [summary](results.json) records compiler and fixture revisions, executable
and manifest digests, and process limits. The file list and manifest match the
[previous snapshot](../2026_12_10_scoped_instances/README.md).

| Fixture | Previously accepted | Accepted | Total | Outcomes |
| --- | ---: | ---: | ---: | --- |
| Agda standard library | 272 | 305 | 1,187 | [JSON](standard_library.json) |
| Cubical | 1 | 1 | 1,091 | [JSON](cubical.json) |
| agda-categories | 2 | 2 | 502 | [JSON](agda_categories.json) |
| agda2hs libraries | 0 | 0 | 103 | [JSON](agda2hs.json) |
| Agda primitive modules | 0 | 0 | 36 | [JSON](agda.json) |
| Total | 275 | 308 | 2,919 | |

Every check completed and all 275 previously accepted files still check.
New accepts include `Data.Nat.Base` (77 definitions), `Data.Unit.Properties`
(12), and `Relation.Nullary.Decidable` (81). The 291 files accepted before the
typed refutation and constructor generalization changes also still check.

- The first rejection for 273 standard library files is now an ambiguous
  constructor at `Data.Fin.Base:59:18`. Its generalized constructor index
  checks, and `Data.List.Base` reaches the same import.
- The first rejection for 439 agda-categories files is now an unsolved
  implicit argument at `Relation.Binary.PropositionalEquality:80:65`.
  `Relation.Nullary.Decidable` checks in full.

The upstream smoke suite remains independent of these native outcomes.
