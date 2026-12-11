# Instantiate and eta-contract call arguments for termination

`Tactic.RingSolver.Core.Polynomial.Base` multiplies polynomials by
well-founded recursion on `Acc _<′_ n`. One call in the mutual block passes
the accessibility proof on unchanged:

```agda
⊠-⅀-inj (acc wf) i≤k x (⅀ y ⊐ j≤k) = ⊠-match (acc wf) (inj-compare i≤k j≤k) x y
```

The field of `acc` has the implicit function type `∀ {y} → y <′ x → Acc y`.
Checking `wf` against it inserts a hidden lambda, so the argument is
elaborated as `acc (λ {y} → wf {_m y})`, where `_m` is a solved
metavariable. agx's termination checker read every lambda as an unrelated
value, so the rebuilt `acc wf` did not count as equal to the pattern `acc wf`.
It then rejected `⊠-step′`. Pinned Agda 2.8.0 accepts the module.

Upstream applies `etaContract <=< traverse reduceCon <=< instantiateFull` to
every argument of a recursive call (`Agda.Termination.TermCheck`). When the
termination walk shapes an argument that is a lambda, it now instantiates the
solved metavariables in that argument. It then contracts `λ x → f x` to `f`
whenever `x` does not occur in `f`, working from the innermost lambda
outwards. A lambda that is still a lambda after contraction stays unrelated,
as before.

Evidence: a two-function `Acc` cycle that is accepted by Agda 2.8.0 with
`acc wf` and with `acc (λ {y} p → wf {y} p)`, and rejected by Agda 2.8.0 with
`acc (λ p → wf (weaken p))` in either hiding. agx agrees on all four after
the change and rejected the first before it. The `termination` test pins the
four cases.
