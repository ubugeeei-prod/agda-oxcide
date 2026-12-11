# Solve constrained dependencies after the variables are bound

With [0622](0622_inverted_fields_of_outer_variables.md),
`Data.List.Fresh` checks, and its dependents stop in
`Data.List.Fresh.Relation.Unary.Any` at 37:5:

```agda
private variable
  x  : A
  xs : List# A R
  pr : x #[ R ] xs

module _ {A : Set a} {R : Rel A r} (P : Pred A p) where
  data Any : List# A R → Set (p ⊔ a ⊔ r) where
    here : P x → Any (cons x xs pr)
```

agx reported that the constructor type is not well-formed after
generalization: `fresh pr.x.A.a pr.R.r pr.x.A pr.R pr.x pr.xs !=<
fresh a r A R x xs`.

## What Agda does

The type of `pr` has its own metavariables `pr.x`, `pr.xs`, and their
dependencies. `cons x xs pr` gives the postponed equation
`fresh _ _ pr.x pr.xs = fresh A R x xs`, where both sides are blocked on
metavariables. Pinned Agda 2.8.0 (`-v tc.generalize:40`) lists those
dependencies as `constrainedMetas` and does not generalize them
(`reallyDontGeneralize`). It generalizes `x`, `xs`, and `pr`. Then the
right side is stuck on the variable `xs`. `useInjectivity` reports
"comparing application of injective function fresh" and compares the
arguments, which solves `pr.x := x` and the others.

## Decision

- `Generalization.generalize` holds back a metavariable made for a
  variable's type, a dependency named like `pr.x`, when a postponed
  equation mentions it. It freezes the other variables and retries the
  equations, then generalizes the held ones that are still unsolved.
- In `use_injectivity`, the other side of the same injective head counts
  as stuck for good when it is blocked on a frozen metavariable. This is
  the same-head comparison that `settled_or_frozen` already allowed for
  two calls stuck on frozen metavariables. A frozen metavariable stands for
  a generalized variable.

## Evidence

- A `generalization` test accepts the reduced program. It also rejects
  the variant whose second `fresh` clause returns `R a x`. There `fresh` is
  not injective, and pinned Agda 2.8.0 reports `UnsolvedConstraints`.
- `Data.List.Fresh.Relation.Unary.Any` checks (16 definitions).
