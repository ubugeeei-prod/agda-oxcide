# 0100: A signature's level may depend on a level it binds

## Decision

Forming `(ℓ : Level) → B` when the level of `B` is still a metavariable, the
level is no longer assumed not to depend on `ℓ` while the function types of
a signature are formed. The sort answered there is `Setω`, the largest it
can be. Everywhere else, and for binders that are not levels, the level is
taken not to depend on the bound variable, as before.

## Rationale

`Substitutive : Rel A ℓ₁ → (ℓ₂ : Level) → Set _` in
`Relation.Binary.Definitions`, whose body is `(P : A → Set p) → …`, stood
before 705 modules of the standard library fixture. To give a function type
a sort, the level of its result was equated with a metavariable that cannot
mention the bound variable. For a bound level that is a guess, and here a
wrong one: the underscore is `… ⊔ suc ℓ₂`.

The sort of a function type is `Setω` when the result's level depends on
the bound level and an ordinary universe when it does not, and the kernel
has no sort that waits to find out. But the sort of a signature is never
used: only that it is a type. So while the function types of a signature are
formed nothing needs to be assumed. As soon as a part of the signature is a
term — an argument, say — its sorts are used again and the old rule
applies.

## Evidence

A named case in `metas_test`: `Substitutive`, an underscore that depends on
the bound level and one that does not, under a hidden binder and under
further binders, and a function type over a level used as a term, which is
in `Setω`. Upstream Agda 2.8.0 agrees on each. `Relation.Binary.Definitions`
of the fixture checks; 66 of its 1,187 modules do.

## Open questions

- Outside signatures, a level that depends on a bound level is still
  rejected: in the type of a field or a constructor, or of a local
  definition's binder.
