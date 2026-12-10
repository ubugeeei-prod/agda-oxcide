# Scoped instance and elaboration compatibility

Run `./x corpus --jobs 8` on clean revision `7598709`. The
[summary](results.json) records the exact compiler and fixture revisions,
executable digest, manifest identity, include roots, and process limits. The
path list and manifest match the [previous snapshot](../2026_12_10_stdlib_expansion/README.md).

| Fixture | Previously accepted | Accepted | Total | Outcomes |
| --- | ---: | ---: | ---: | --- |
| Agda standard library | 264 | 272 | 1,187 | [JSON](standard_library.json) |
| Cubical | 1 | 1 | 1,091 | [JSON](cubical.json) |
| agda-categories | 2 | 2 | 502 | [JSON](agda_categories.json) |
| agda2hs libraries | 0 | 0 | 103 | [JSON](agda2hs.json) |
| Agda primitive modules | 0 | 0 | 36 | [JSON](agda.json) |
| Total | 267 | 275 | 2,919 | |

All checks completed and all 267 previously accepted modules still check.
Scoped instance search adds `Data.Default` and
`Effect.Monad.Identity.Instances`. Six divisibility modules also check after
constructor overloads are retained across imports. The full accepted path
list and every remaining diagnostic are in the JSON files above.

- `Data.Nat.Base` now reaches the repeated pattern variable at 417:15 after
  checking its instances and refining its absurd patterns. That diagnostic
  is the first rejection for 396 standard library files.
- `Relation.Nullary.Decidable` reaches the inline `with` pattern at 81:29
  after inferring its local signature from the enclosing clause. That location
  is the first rejection for 430 agda-categories files.
- `Haskell.Prim` parses completely. Erasure checking at its first `@0`
  annotation is the first rejection for 45 agda2hs files in the combined run.

These are direct `agx check` results. `./x oracle` exercises the upstream
checker independently and verifies the expected rejection of the owned
negative fixture.
