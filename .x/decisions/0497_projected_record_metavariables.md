# Expand projected record metavariables and defer levels and splits they block

`Data.Product.Nary.NonDependent` blocked 22 stdlib modules at

```agda
Product : ∀ n {ls} → Sets n ls → Set (⨆ n ls)
Product 0       _        = ⊤
Product 1       (a , _)  = a
Product (suc n) (a , as) = a × Product n as
```

agx checks the last clause in the branch where the `1` clause has already
made `n` a successor. There `Sets n _ls` unfolds to a pair type over
`_ls .fst` and `_ls .snd`. Three gaps followed:

- **Projected metavariable.** `lsuc (_ls .fst)` was compared with
  `lsuc (ls .snd .fst)`. A metavariable under a projection is not a
  pattern, so the comparison failed. Agda expands a metavariable of a
  record type with eta into the record of its fields before it compares a
  projection of it. Core metavariables carry no type, so the unifier cannot
  do this. `Session.unify` now calls the new `expand_projected` hook
  (`Metas.expand_projected`) when a comparison fails. The hook expands each
  unsolved metavariable that either side projects, if its obligation records
  an eta record type, and the comparison runs again. Generalizable
  variables are never expanded, as before
  ([0472](0472_generalized_obligation_scope.md)). A comparison that still
  fails reports the same mismatch.
- **Level over a stuck call.** `lsuc (⨆ n _b)` against `lsuc (⨆ n (ls .snd .snd))`
  raised `Mismatch`, because an atom stuck on the variable `n` did not count
  as flexible. Agda postpones this equation, and here the
  `Sets n _b` argument then solves `_b`. `Unify.unify_level` now treats a
  stuck atom that mentions an unsolved metavariable as flexible, so it
  postpones. A postponed equation that stays unsolved is still reported.
- **Split on a computed type.** `Levelₙ (l , _) zero = l` matches a pair on
  `Levels n` before the `Fin n` split makes `n` a successor. A split on a
  slot whose type is a stuck call now raises `Undecided_split`, so the
  other columns are tried first, as for an undecided constructor. If every
  column stays undecided, the original error is reported.

The unification lane agreed that the expansion belongs in elab. It was
told about the `unify_level` change before the push.

Evidence: a `metas` test pins the `Product` clauses, and a `clauses` test
pins the split order with a rejection for a type that never becomes a
datatype. Pinned Agda 2.8.0 accepts the first two and rejects the last.
`Data.Product.Nary.NonDependent` and the modules blocked on it now check.
The split order also settles the feature cases
`ch23_withabstraction/ex11_lemma_abstracted`, which is now accepted, and
`ex12_lemma_not_abstracted`, which is now rejected for the `UnequalTerms`
reason that Agda gives. The lane's stdlib sweep gained 6 modules with no
regressions.

Open: agx solves `f n ?m = f n k` by comparing the spines of a stuck call.
Agda leaves it unsolved, because the second argument of `f` is nonvariant
and `compareElims` skips nonvariant arguments. The unification lane is
adding that polarity mask. The postponement above does not depend on it.
