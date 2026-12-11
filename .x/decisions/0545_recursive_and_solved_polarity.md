# Read polarity through recursive calls and solved metavariables

`Tactic.RingSolver.Core.Polynomial.Base` proves

```agda
space : ∀ {n} → Fin n → ℕ
space f = suc (go f)
  where
  go : ∀ {n} → Fin n → ℕ
  go {suc n} Fin.zero = n
  go (Fin.suc x) = go x

space≤′n : ∀ {n} (x : Fin n) → space x ≤′ n
space≤′n (suc x) = ≤′-step (space≤′n x)
```

The last clause compares `go n x n′ x′` with `go (suc n) (suc x) n′ x′`.
The first two arguments are the where-module's parameters. Pinned Agda 2.8.0
finds them `Nonvariant` and skips them
([0514](0514_stuck_call_arguments.md)). agx compared them and failed, so
ten stdlib modules stopped there. They now stop at a later declaration. `Unify.nonvariant_arguments` marked them
as used for two reasons:

- **A recursive call.** `go x` passes the parameters on in their own
  positions. Upstream computes polarity from the occurrence graph of the
  positivity checker. An edge from an argument back to the same argument
  of the same function adds no occurrence at the fixpoint. An argument
  that a recursive call passes as the same variable in its own position
  now counts as unused. Any other argument of the call counts as before.
- **Solved metavariables.** The checked clauses and the function type keep
  the metavariables solved after them, such as the implicit `{n}` of the
  recursive call and the type of the binder in `∀ {n}`. Each is applied
  to every variable in scope. Upstream instantiates metavariables before
  it computes polarity. `Unify.instantiate_solved` now replaces solved
  metavariables by their solutions, and reduces nothing else, before the
  clauses and the type are scanned.

The change also removes a wrong acceptance. For
`f zero m = zero; f (suc n) m = f n m`, agx solved `f n ?m = f n k` with
`?m := k`. Agda 2.8.0 leaves `?m` unsolved, because `m` is nonvariant.

Evidence: a `unify` test covers recursive calls with own, swapped, and
computed arguments, solved and open metavariables in a body and in a
later argument's type, and `instantiate_solved` on every other term form.
A `metas` test pins both programs above against Agda 2.8.0. The stdlib
sweep lost no module. `Polynomial.Base` now stops at a forward-declared
function.
