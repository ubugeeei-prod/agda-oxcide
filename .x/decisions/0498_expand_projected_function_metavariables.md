# 0498 Expand a projected metavariable of a function type into a record

`Categories.Functor.Construction.Constant` defines
`constˡ c = const c ※ idF`. The implicit category `D₁` of `_※_` is fixed
only by `Product D₁ D₂ = Product C D`. Both sides reduce to records, and the
field `equiv` gives, under the binders of the hom-set arguments, equations
such as `?equiv {proj₁ A} {proj₁ B} .refl {proj₁ x} = C.Equiv.refl`. agx
already expanded an unsolved metavariable whose type is an eta record into
the record constructor applied to field metavariables, which turns
`?D₁ .equiv` into the field metavariable `?equiv`. That metavariable has the
function type `∀ {A B} → IsEquivalence _≈_`, so it stayed whole, its
projected equation stayed postponed, and the declaration ended with
`unsolved metavariable`. This first diagnostic stopped 252 of the 502
agda-categories modules at dd5fbe1.

[0497](0497_projected_record_metavariables.md) expands a projected
metavariable of a record type when a comparison fails. This record extends
the same expansion to a metavariable of a function type into a record.

## Decision

When the type obligations of a declaration are settled, a metavariable of
type `Δ → R`, with `R` a record with eta-equality, becomes
`λ Δ → c (?f₁ Δ) … (?fₙ Δ)`, a fresh metavariable per relevant field in the
extended context. This happens only when a postponed equation has that
metavariable at its head with a projection in its spine. Irrelevant fields
stay erased, and metavariables that stand for generalizable variables are
never expanded, as before.

Upstream does the same. `Agda.TypeChecking.MetaVars.assignE` calls
`etaExpandMeta [Records]` when the spine of a metavariable contains a
projection and then compares again; `etaExpandMeta` opens the telescope of
the metavariable's type and builds the record constructor under it. The
pinned `v2.8.0` fixture is the reference.

Expanding every function-typed metavariable eagerly, as agx does for a
plain record type, cost five agda-categories modules: the
`Data.Product.Properties` lemma `×-≡,≡↔≡` passes pattern lambdas to
`mk↔ₛ′`, and an early expansion of the functions it infers left an
implicit argument unsolved. The projection condition keeps that module and
those five accepted.

## Evidence

A local run of all 502 agda-categories modules at `0119615e`, with this
change and a dotted-field fix that
[0493](0493_overloaded_projections.md) supersedes, accepted 203 against
152 before, with no module lost. The standard library
kept every module it accepted. The unit case in `metas_test.ml` reproduces
the shape with a three-field category and rejects the variant in which no
equation determines the category. Agda 2.8.0 accepts the first and rejects
the second.
