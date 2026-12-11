# Infer a lambda with clauses through a type metavariable

`Tactic.RingSolver.Core.Polynomial.Homomorphism.Multiplication` stopped at
230:12 with "a pattern-matching lambda needs an expected type". The clause
of `⊠-cons-hom` passes `step` to `poly-foldR`, and its `where` block
defines `step = λ { (z ⊐ j≤n) {ys₁} zs ys≋zs → … }` without a signature.
A repro:

```agda
app : (ℕ → ℕ) → ℕ → ℕ
app f n = f n

g : ℕ → ℕ
g n = app step n
  where
  step = λ { zero → zero ; (suc m) → m }
```

Pinned Agda 2.8.0 accepts it. The fallback case of Agda's `inferExpr`
checks an expression against a new type metavariable. `checkExtendedLambda`
postpones a lambda with clauses until its type is known, and the parent
clause solves that type when it applies `step`.

agx inferred the body of a definition without a signature and refused a
lambda with clauses there. `Expression.infer` now checks it against a new
type metavariable. `check` already postpones a lambda with clauses while
its domain is a metavariable (`waits_for_domain`, `postpone_lambda`), and
the declaration that a `where` block belongs to settles the obligation.

If nothing fixes even that the type is a function type, Agda reports
UnsolvedConstraints. agx used to check such a lambda against the bare
metavariable, which reported "too many arguments". `Metas.ambiguous_constructor`
now reports "unsolved constraint" for it. `f = λ { zero → zero ; (suc n) → n }`
is rejected that way, as by Agda. An absurd lambda is still refused when
its type is inferred. Its check is not postponed.

## Evidence

- `expression`: the repro is accepted, and the lambda without a use is
  rejected with an unsolved constraint.
- The stdlib sweep goes from 1,063 to 1,071 modules accepted at the same
  base (3816f987), with no regressions and no other changed diagnostic:
  the `Multiplication`, `Exponentiation`, and `Homomorphism` modules of the
  ring solver, `Tactic.RingSolver`, `Tactic.RingSolver.NonReflective`, and
  the ring solvers of `Data.Nat`, `Data.Integer`, and
  `Data.Rational.Unnormalised`.
