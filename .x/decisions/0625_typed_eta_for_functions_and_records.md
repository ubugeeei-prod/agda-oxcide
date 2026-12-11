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

## Retried equations

A postponed equation was retried without a type, so

```agda
record Box (y z : ⊤) : Set where
  field
    n : ℕ
    eq : H n y ≡ H n z
    fix : n ≡ zero

test y z = record { n = _ ; eq = refl ; fix = refl }
```

with `H zero t = g t` for a postulate `g : ⊤ → Bool`, failed with
`g y !=< g z` once `fix` had solved `_n`. Pinned Agda 2.8.0 accepts it,
because upstream retries the constraint at its type and `compareElims`
compares `y` and `z` at `⊤`.

The unifier does not store the type of an equation where it postpones
one. When the untyped retry of an equation fails and both sides apply one
global head, or are calls stuck on variables, `equate_retried` compares
their arguments at the head's type with `equate_spine`. `retry` and
`wake` both use it. A variable head has no recorded type, so it still
fails.

- `expression_test` "should retry a postponed equation at its head's
  type" accepts the program above and rejects it at `Bool`, as Agda does
  with `UnequalTerms`.
- `unify_test` "should retry an equation of one global head at the head's
  type" covers `retry` and `wake` with a definition and a rigidly stuck
  call, and arguments of `ℕ` and different heads that still differ.

## Open questions

- A retried equation whose head is a variable, or whose difference is
  nested under a constructor or a binder, is still compared without its
  type. That needs the context types and the equation's type stored where
  the unifier postpones.

## Corpus

On the testbox, against base `682c21af`, 0622 through this change take the
standard library from 988 to 995 accepted modules. The typed comparison
adds `Data.Refinement`, its `Properties`, and
`Data.Refinement.Relation.Unary.All` (`v ≡ v !=< v ≡ (v .value , …)`
before). No module of the five fixtures was lost. agda-categories moved
from 436 to 438, with modules near the time limit changing in both
directions.
