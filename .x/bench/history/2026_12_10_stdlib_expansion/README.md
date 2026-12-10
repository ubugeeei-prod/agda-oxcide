# Standard library compatibility expansion

Run `./x corpus --jobs 8` on the clean `3b5ca04` revision. The
[summary](results.json) records the exact compiler and fixture revisions,
manifest and executable digests, include roots, commands, and limits.
Compare the same paths and manifest with the
[previous snapshot](../2026_12_10_parallel_trunk/README.md).

| Fixture | Previously accepted | Accepted | Total | Outcomes |
| --- | ---: | ---: | ---: | --- |
| Agda standard library | 187 | 264 | 1,187 | [JSON](standard_library.json) |
| Cubical | 1 | 1 | 1,091 | [JSON](cubical.json) |
| agda-categories | 1 | 2 | 502 | [JSON](agda_categories.json) |
| agda2hs libraries | 0 | 0 | 103 | [JSON](agda2hs.json) |
| Agda primitive modules | 0 | 0 | 36 | [JSON](agda.json) |
| Total | 189 | 267 | 2,919 | |

Every check completed and every previously accepted module still checks.
New accepts include `Axiom.UniquenessOfIdentityProofs` (6 definitions),
`Function.Bundles` (1,021), `Effect.Monad` (155), and agda-categories'
`Function.Construct.Setoid`. The snapshot includes individual outcomes for
every file, so a moved diagnostic remains a rejection.

The [rigid return analysis](../../../decisions/0137_rigid_return_head.md) and
[argument pruning](../../../decisions/0141_prune_rigid_application_arguments.md)
resolve blocked implicit arguments. The [ordinary do statements](../../../decisions/0140_do_statement_lowering.md)
and [qualified operators](../../../decisions/0143_qualified_operator_parts.md)
allow the standard library's monad interface and its clients to check.

Instance declarations in `Data.Nat.Base` are the first rejection for 395
standard library modules. Full `Data.List.Base` reaches that import after
parsing its [named where blocks](../../../decisions/0139_named_where_modules.md)
and [irrefutable lambda patterns](../../../decisions/0142_irrefutable_lambda_binders.md).
429 agda-categories modules reach `Relation.Nullary.Decidable:63:12`, where an
inferred binder type is unresolved at a constructor pattern.
