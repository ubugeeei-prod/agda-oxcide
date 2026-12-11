# Pinned Agda fixture compatibility

The development checker at `8ef6d7b` completed all 2,919 checks on
2026-12-11. The pinned inputs and their ordered file lists match the run
at `9c02d65`. Every previously accepted module still checks.

| Fixture | Baseline accepted | Accepted | Total | Outcomes |
| --- | ---: | ---: | ---: | --- |
| Agda standard library | 687 | 691 | 1,187 | [JSON](standard_library.json) |
| Cubical | 1 | 1 | 1,091 | [JSON](cubical.json) |
| agda-categories | 100 | 100 | 502 | [JSON](agda_categories.json) |
| agda2hs libraries | 0 | 0 | 103 | [JSON](agda2hs.json) |
| Agda primitive modules | 0 | 0 | 36 | [JSON](agda.json) |
| Total | 788 | 792 | 2,919 | |

The newly accepted roots are `Data.List.Kleene`, `Data.List.Kleene.Base`,
`Data.List.Kleene.AsList`, and `Data.Vec.Membership.Propositional.Properties`.

An eight-worker attempt hit the 30-second deadline for `Data.Bool.Solver`.
It checked all 118 definitions in an isolated replay. The retained full
run used the same checker binary with four workers and the original
deadline. It recorded zero incomplete results. The [run metadata](results.json)
contains the compiler and fixture revisions, binary digest, and process limits.

```sh
./x corpus --jobs 4 --output .tools/fixture_compatibility
```
