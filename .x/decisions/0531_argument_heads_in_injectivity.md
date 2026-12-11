# Count a returned argument as a head when inverting a function

`Relation.Nary` defines

```agda
∃⟨_⟩ : ∀ {n ls r} {as : Sets n ls} → as ⇉ Set r → Set (r ⊔ (⨆ n ls))
∃⟨_⟩ = quantₙ Unary.Satisfiable _
```

The `_` is solved from `Arrows _n _as (Set r′) = Arrows n as (Set r)`.
`Arrows zero _ b = b` returns an argument, so agx did not consider
`Arrows` injective. It postponed the equation and reported `_n`
unsolved. Pinned Agda 2.8.0 accepts the definition.

Upstream `checkInjectivity` (`Agda.TypeChecking.Injectivity`) records a
clause whose body is a bare pattern variable as a head at that argument
position (`topLevelArg`). A variable bound inside a constructor pattern
makes the function non-injective. `functionInverse` then replaces each
such head with the head of the blocked call's argument at that position
(`instantiateVarHeads`, using `headSymbol'`). The function is inverted
only if that argument is stuck for good and has a head. If the head is
the function itself, the call could reduce to the other side, so
upstream postpones (`canReduceToSelf`).

`Unify.constructor_headed` now takes the blocked spine and follows these
rules:

- A body that is a variable bound by `Bind` and never split counts as a
  head at its argument position.
- That argument must force to a constructor of a type without eta, a
  function type, a sort, a variable, a definition other than the function,
  or a call of another function that is stuck for good.
- A metavariable, a literal, a lambda, or a call of the same function
  makes the comparison wait.

A record with eta is excluded because upstream compares such a value by
its projections, and a projected call is over-applied, which disables the
inversion (`checkOverapplication`).

Evidence: pinned Agda 2.8.0 accepts `F ?n Set = F n Set` for
`F zero b = b` with a `Pi` or another bare variable in the other clause.
It postpones the equation when the other clause returns `F n b`, and when
the argument is itself a stuck `select` call
(`select ?h (select c r) = select c (select c r)`). It solves
`select ?h r = select c r`. A `metas` test pins these cases, and a `unify`
test covers each argument shape.

The stdlib sweep gained `Data.List.NonEmpty.Properties`,
`Data.Vec.Recursive` (with its `Categorical`, `Effectful`, and
`Properties` modules), and `Text.Printf.Generic`, with no regressions.

Open: `Relation.Nary` now stops at `_⇒_ = liftₙ 2 _ (λ A B → A → B)`.
The returned argument there is `_bs .fst`, which Agda solves to `Set _`
while it checks the lambda. agx leaves `{B : Set₁} {R : Set₁} → (B → R)`
unsolved for `λ A → A → A`, which Agda 2.8.0 accepts.
