# Fields determined by a refined record variable

`Data.Container.Relation.Binary.Pointwise.Properties` stopped at 30:43,
`sym R-sym (≡.refl , f) = ≡.refl , λ p → R-sym (f p)`, with "this implicit
argument cannot be inferred", and six modules that import it did too. The
repro needs only a match on the first fields of two pairs:

```agda
module _ {S X : Set} where
  first : ∀ {x y : Σ S (λ _ → X)} → fst x ≡ fst y → X
  first {x} {y} refl = snd x
```

Pinned Agda 2.8.0 accepts it. Agda's unifier eta-expands `x` and `y` to
solve `fst x = fst y`, and binds `x₁`, `x₂`, and `y₂`. A metavariable
created in the clause is applied to those three distinct variables.

agx refines the later slot to `y := (fst x , snd y)` and keeps both slots
bound (`Indices.unify_indices`, `solve_field`). A metavariable in the clause
is applied to `x` and `(fst x , snd y)`. Since d9766602, the pattern
inverse takes a record constructor apart as Agda's `inverseSubst` does, but
it refused the field `fst x`, because `x` is an argument itself. Every
metavariable of the right-hand side, even the levels of `snd`, stayed
unsolved.

The field `fst x` stands for `x₁`, which in agx's context is reached
through `x`. `Rename.invert_fields` now skips a projection of a variable
that an earlier argument gives at a position of its own, and the solution
reads it through that argument. A repeated variable has no such position,
so a field over it still leaves the inverse undefined.

## Difference from upstream

A spine written by hand as `?m x (fst x , y)` is accepted here. Agda would
eta-expand `x`, find `x₁` twice, and leave the equation unsolved. agx
creates such spines only from the refinement above, where Agda's context
has no such repetition.

## Evidence

- `unify`: `?F x (fst x , snd y)` is solved for `snd y` and for `fst x`, and
  stays open when `x` is repeated.
- `metas`: the module above, with `snd x` and with `snd y`.
- The stdlib sweep goes from 1,056 to 1,063 modules accepted at the same
  base (b7fb9c06), with no regressions: `Data.Container` and its
  `Fixpoints.Guarded`, `FreeMonad`, `Morphism.Properties`, `Properties`,
  `Relation.Binary.Equality.Setoid`, and
  `Relation.Binary.Pointwise.Properties`.
