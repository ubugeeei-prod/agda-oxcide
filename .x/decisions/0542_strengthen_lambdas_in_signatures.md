# Strengthen pattern lambdas in signatures

`Data.Tree.AVL.Indexed.Relation.Unary.Any.Properties.Lookup` states

```agda
lookup⁻ : (t : Tree V l u h) (k : Key) (v : Val k) (seg : l < k < u) →
          AVL.lookup t k seg ≡ just v →
          Any (λ{ (k′ , v′) → ∃ λ k′≈k → respects k′≈k v′ ≡ v}) t
lookup⁻ (node (k′ , v′) l r bal) k v (l<k , k<u) eq with compare k′ k
```

agx checks the codomain of `A → B` under a binder for `A`, so the pattern
lambda's helper captured the unnamed equation. The `with` then abstracts
`compare k′ k` from the equation's type, and the helper's argument no
longer had the type the helper expects. agx reported that the generated
with-function's type is not well-formed. Pinned Agda 2.8.0 checks the
codomain of a non-dependent arrow outside the binder, so its helper never
sees the equation, and it accepts the module.

[0359](0359_strengthen_pattern_lambda_captures.md) already drops the
captures a helper does not use, but two conditions skipped it here:

- It never ran while a signature was generalizing. Every type signature
  runs in that mode, even one without generalizable variables. The pass
  needs no exception for it: a retained capture whose type mentions a
  metavariable still keeps the original helper, and a dropped capture's
  type is never consulted.
- It kept the helper whenever its type or tree mentioned a metavariable.
  Metavariables solved after the lambda was checked, such as the level and
  carrier of `_≡_` in its body, are applied to every capture. The pass now
  replaces solved metavariables by their solutions
  (`Generalization.zonk`) before it scans the helper, and installs those
  terms. An unsolved metavariable still keeps the original helper.

Evidence: a `declarations` test pins the shape above with a generalizable
variable and a lambda that splits on a natural number. Pinned Agda 2.8.0
accepts it, and agx rejected it before this change.
