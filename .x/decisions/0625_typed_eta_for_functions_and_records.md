# Compare functions and records by eta at their types

[0586](0586_compare_neutral_spines_at_their_types.md) added a typed
comparison, `equate_argument`, that runs after the untyped comparison of
two types has failed. It compared the arguments of one head at the head's
domains, so arguments of a singleton type were equal. It did not apply eta
at a function type or at a record type, so agx rejected

```agda
under : (g : ⊤ → Bool) → (λ (y : ⊤) (z : ⊤) → g y) ≡ (λ y z → g z)
under g = refl

fields : (g : R → Bool) (r : R) (u : ⊤) → g r ≡ g (mk (a r) u)
fields g r u = refl
```

where `R` is a record with eta and fields `a : Bool` and `b : ⊤`. Pinned
Agda 2.8.0 accepts both.

## What Agda does

Upstream's `compareTerm` dispatches on the type. At a function type it
compares the two values applied to a fresh variable at the codomain. At a
record type with eta, it compares two neutral values with `compareAtom`,
and otherwise eta-expands both and compares the fields at their types.
The second field `r .b = u` is then compared at `⊤` and holds by eta.

## Decision

`equate_argument` now looks at the type first:

- At a function type, it applies both values to a fresh variable and
  compares the results at the codomain one level deeper. The variable's
  type is the domain, which `variable_type` now reports for it.
- At a record type with eta, fully applied, a constructor and a neutral
  value are compared by projecting each relevant field, at the field's
  type instantiated with the left side's earlier fields. Two neutral values
  keep the head comparison of 0586, and a metavariable keeps the untyped
  path, as in upstream.

The remaining cases moved unchanged into `equate_neutral`. Both kinds of
eta are definitional equalities, so the comparison stays sound. It still
runs only after the untyped comparison has failed, and it still assigns no
metavariable outside the proof case of
[0601](0601_proofs_of_a_proposition_are_equal.md).

## Evidence

- `expression_test` "should compare functions and records by eta at their
  types" accepts eta under two lambdas, a lambda whose bound variable is
  the head, a record compared in either order, a record inside a function
  result, and a record with a dependent field. It rejects the lambda
  comparison at `Bool`, a field that differs (`mk true u`), and a record
  without eta. Pinned Agda 2.8.0 accepts and rejects the same programs,
  with `UnequalTerms` for each rejection.

## Open questions

- Postponed equations are still retried without their types. A typed
  retry needs the type stored with the equation, which the unifier does not
  have where it postpones.
