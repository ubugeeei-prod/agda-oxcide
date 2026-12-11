# Pinned Agda fixture compatibility

The development checker at `f102778` completed all 2,919 checks on
2026-12-11. It accepted 810 modules and rejected 2,109. The fixture
revisions, ordered file paths, and checker arguments match the
[previous complete run at `8ef6d7b`](../2026_12_11_fixture_compatibility/README.md).
Every previously accepted module still checks.

| Fixture | Previous accepted | Accepted | Total | Outcomes |
| --- | ---: | ---: | ---: | --- |
| Agda standard library | 691 | 694 | 1,187 | [JSON](standard_library.json) |
| Cubical | 1 | 1 | 1,091 | [JSON](cubical.json) |
| agda-categories | 100 | 115 | 502 | [JSON](agda_categories.json) |
| agda2hs libraries | 0 | 0 | 103 | [JSON](agda2hs.json) |
| Agda primitive modules | 0 | 0 | 36 | [JSON](agda.json) |
| Total | 792 | 810 | 2,919 | |

The standard library gained `Data.List.Relation.Unary.Any.Properties`,
`Relation.Binary.Construct.Closure.Reflexive.Properties`, and
`Relation.Binary.Construct.Closure.Reflexive.Properties.WithK`.

agda-categories gained these modules.

- `Categories.Category.Construction.Cones`
- `Categories.Category.Construction.Core`
- `Categories.Category.Construction.F-Algebras`
- `Categories.Category.Instance.SingletonSet`
- `Categories.Diagram.SubobjectClassifier`
- `Categories.Functor.Construction.Zero`
- `Categories.Morphism.IsoEquiv`
- `Categories.Object.Cokernel`
- `Categories.Object.Duality`
- `Categories.Object.Initial`
- `Categories.Object.Kernel`
- `Categories.Object.NaturalNumbers`
- `Categories.Object.Product.Construction`
- `Categories.Object.Terminal`
- `Categories.Object.Zero`

The run used pinned OxCaml 5.4.0+ox on Apple Silicon macOS, three
concurrent checks, and a 30-second deadline per process.
`Data.Bool.Solver` checked all 118 definitions within that deadline.
In an earlier four-worker run at `acc4fcb`, this module reached the
deadline. It passed when replayed in isolation.

The [run metadata](results.json) records the exact compiler and fixture
revisions, binary and manifest digests, and process limits. All outcome
files are the complete run's original output.

```sh
DUNE_ROOT="$PWD" ./x corpus --jobs 3 --output .tools/corpus_f102778_j3
```
