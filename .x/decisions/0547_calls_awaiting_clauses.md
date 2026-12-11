# Compare calls of a function declared ahead of its clauses

`Tactic.RingSolver.Core.Polynomial.Base` declares, in one mutual group,

```agda
Coeff : ℕ → Set ℓ₁
Normalised : ∀ {i} → Coeff i + → Set

data FlatPoly where
  ⅀ : ∀ {n} (xs : Coeff n +) {xn : Normalised xs} → FlatPoly (suc n)

Coeff n = PowInd (NonZero n)
```

Checking `Normalised xs` solves `i` from `Coeff _i = Coeff n` before
`Coeff` has clauses. agx blocks a call of such a function on its missing
clauses, so it postponed the equation. The constructor was finished with
`_i` unsolved, and ten stdlib modules stopped there. Pinned Agda 2.8.0
does not block on missing clauses. It reduces the call to a neutral term
and compares the arguments of two calls of the same function.

`Unify.unify` now treats two calls of the same function that are blocked
only on that function's missing clauses as stuck for good. It compares
their arguments, with the polarity mask
([0514](0514_stuck_call_arguments.md)), which is empty while no tree
exists. A call blocked on another function's clauses still waits.

This also changes a rejection. `G x` with `x : F 1` and `G : F 0 → Set`,
where `F`'s clauses come later, now fails at once with `F 1 !=< F 0`, as
Agda reports `1 != 0`. Before, agx reported an unsolved constraint.

Evidence: a `unify` test compares the arguments, rejects differing
literals, and leaves a call blocked on another function waiting. A `metas`
test pins both programs against Agda 2.8.0. `Polynomial.Base` now stops at
a positivity check. `Data.Record` now stops at its postfix constructor
`_,`, and its conformance expectation records that.
