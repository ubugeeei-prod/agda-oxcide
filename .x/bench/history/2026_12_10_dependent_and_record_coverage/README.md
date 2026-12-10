# Dependent coverage and record operator compatibility

Build and verify clean revision `46ed161` with `./x check`. Run the compiled
corpus tool on that development build.

```sh
_build/default/.x/bench/bench.exe corpus _build/default/agda-oxcide/bin/agx.exe \
  --jobs 8 --output .tools/dependent_and_record_corpus
```

The [summary](results.json) records compiler and fixture revisions, executable
and manifest digests, and process limits. All ordered file lists match the
[previous snapshot](../2026_12_10_with_patterns/README.md).

| Fixture | Previously accepted | Accepted | Total | Outcomes |
| --- | ---: | ---: | ---: | --- |
| Agda standard library | 305 | 316 | 1,187 | [JSON](standard_library.json) |
| Cubical | 1 | 1 | 1,091 | [JSON](cubical.json) |
| agda-categories | 2 | 34 | 502 | [JSON](agda_categories.json) |
| agda2hs libraries | 0 | 0 | 103 | [JSON](agda2hs.json) |
| Agda primitive modules | 0 | 0 | 36 | [JSON](agda.json) |
| Total | 308 | 351 | 2,919 | |

Every check completed and all 308 previously accepted files still check.
New accepts include `Relation.Binary.PropositionalEquality` (15 definitions)
and `Categories.Category.Core` (54 definitions).

- `Data.Fin.Base` now checks `inject!` and `inject≤`. Its overloaded `suc` in
  `cong suc` at line 135 is the first rejection for 274 standard library files.
- The first rejection for 356 agda-categories files is a type mismatch at
  `Categories.Morphism.Reasoning.Core:100:26`.

The upstream oracle smoke tests passed independently of these native outcomes.
