# A record constructor application is not above its fields

`Tactic.RingSolver.Core.Polynomial.Semantics` evaluates polynomials with
three mutually recursive functions:

```agda
(x , (∹ xs)) ⟦∷⟧ (ρ , ρs) = ρ * ⅀⟦ xs ⟧ (ρ , ρs) + ⟦ x ⟧ ρs
⅀⟦ x ≠0 Δ i & xs ⟧ (ρ , ρs) = ((x , xs) ⟦∷⟧ (ρ , ρs)) *⟨ ρ ⟩^ i
⟦ ⅀ xs ⊐ i≤n ⟧ Ρ = ⅀⟦ xs ⟧ (drop-1 i≤n Ρ)
```

The call from `⅀⟦_⟧` passes the pair `(x , xs)`, whose fields are at most
the pattern `x ≠0 Δ i & xs`, since every constructor in that pattern builds
a record with eta. agx placed every constructor application one step above
its fields, so the pair was unrelated to the pattern, and agx rejected
`_⟦∷⟧_`. Pinned Agda 2.8.0 accepts the module.

Pinned Agda 2.8.0 treats a record constructor application differently from
a datatype constructor application. With a record pair `_,_` and

```agda
f (w leaf) = 0
f (w (c x)) = g (x , x)
g (x , y) = f (w x)
```

Agda accepts the definitions when `w` constructs a record, with eta or as a
`pattern` record without eta. It rejects them when `w` is a datatype
constructor. Datatype patterns on both sides (`data P` instead of the record
pair) are accepted with either `w`, because there the descent through `c`
already suffices.

`Termination.constructed` now takes the infimum of the fields' orders
without the step for a record constructor. A datatype constructor keeps the
step. Repeating a call through a record constructor alone, as in
`f x = f (w x)`, still yields `≤`, not `<`, so it is still rejected.

Evidence: the `termination` test pins the three cases above. The stdlib sweep
went from 939 to 956 modules accepted. That run also includes other lanes'
commits from the same interval. It gained `Polynomial.Semantics` and the
`Homomorphism` modules for constants, lemmas, negation, and variables, with
no regressions. `Homomorphism.Addition` still stops at the termination of
`⊞-hom`.
