# Compare a local definition's calls where it is used

`Data.Tree.AVL.Indexed.Relation.Unary.Any.Properties.HeadTail` defines
`headTail-tail⁻` with

```agda
... | inj₂ (inj₁ pl) using p⁻ ← headTail-tail⁻ t₁₂ pl with bal
-- This match on `bal` shows the termination checker that `h` decreases.
...   | ∼+ = left p⁻
```

Pinned Agda 2.8.0 substitutes the `using` binding where it is used, so
the recursive call lands in the clauses of the with-function over `bal`.
There, matching the balance proof makes the index `h` a constructor form
above the index of `t₁₂`. agx failed the termination check for two reasons:

- `Termination.check` compared the calls of a `Bound` definition at the
  point of definition, before the split on `bal` refined `h`.
- `Clauses.index_refinements` kept only constructor and literal shapes. In
  the `∼-` branch, the equation that identifies the index of `t₁₂` with the
  balance proof's `n` was dropped. That left `h = suc n` unrelated to the
  argument of the call.

The walk now carries the local definitions of a branch to its leaves.
A definition's calls are compared at each leaf that uses it, directly or
through another definition, with the leaf's refined patterns. A definition
that no leaf uses contributes no call, as in Agda. Index refinements now
also keep a variable that an equation identifies with another.

The `termination` test pins three cases: the accepted shape, the same
definition with a catch-all match, and a call reached only through a
pattern-variable alias. Pinned Agda 2.8.0 accepts the first and rejects
the other two with a termination error, and agx now agrees on all three.
