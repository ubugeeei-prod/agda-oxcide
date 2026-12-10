# Parallel trunk compatibility

This snapshot checks the same 2,919 modules as the
[previous run](../2026_12_10_elab_compatibility/README.md) using the native
corpus command. The [summary](results.json) records the exact main
revision, executable and manifest digests, fixture revisions, commands,
and limits. The compiler was built from a clean checkout.

```sh
./x corpus --jobs 8 --output .tools/trunk_corpus
```

| Fixture | Previously accepted | Accepted | Total | Outcomes |
| --- | ---: | ---: | ---: | --- |
| Agda standard library | 183 | 187 | 1,187 | [JSON](standard_library.json) |
| Cubical | 1 | 1 | 1,091 | [JSON](cubical.json) |
| agda-categories | 1 | 1 | 502 | [JSON](agda_categories.json) |
| agda2hs libraries | 0 | 0 | 103 | [JSON](agda2hs.json) |
| Agda primitive modules | 0 | 0 | 36 | [JSON](agda.json) |
| Total | 185 | 189 | 2,919 | |

All previously accepted modules still check. The four newly accepted
modules are `Effect.Monad.Reader.Transformer.Base`,
`Function.Consequences.Propositional`, `Function.Strict`, and `Strict`.
Every rejection returned a checker diagnostic and every check completed.

The [lexical capture](../../../decisions/0132_capture_generalizable_parameters.md)
and [strict primitive](../../../decisions/0133_strict_primitive_reduction.md)
changes remove two earlier blockers. The 47 agda-categories modules
previously blocked on `Agda.Builtin.Strict` reach the implicit argument
in `Function.Bundles` after both changes. The upstream oracle smoke suite
checks its own entrypoints independently.
