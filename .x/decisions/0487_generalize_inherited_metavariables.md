# Generalize the metavariables a solved variable leaves open

`Data.Tree.AVL.Map.Relation.Unary.Any` declares `P : Pred V p`, with
`V : Set v`, and writes

```agda
Any : {V : Set v} → Pred (Key × V) p → Pred (Map V) (a ⊔ ℓ₂ ⊔ v ⊔ p)
map : P ⊆ Q → Any P ⊆ Any Q
```

Elaborating `Any P` solves the metavariable for the generalizable `V` to
`Key × V′`, where `V′` is the implicit argument of `Any`. Nothing else
determines `V′`, and agx reported it as an unsolved implicit argument.
Pinned Agda 2.8.0 generalizes it. A metavariable in the instantiation of a
generalized metavariable is generalized as well, and named after it.
The user manual's `xs.n.1` example
(`ch22_generalization_of_declared_variables/ex10_partially_solved_meta`) shows
the same rule.

`Generalization.generalize` now first collects, from each solved
generalized metavariable, the open metavariables of its solution. It takes
a metavariable only if all of these hold:

- the signature made it, so it is at or after the new `mark` of the scope;
- it stands over the signature's context alone; one made under a binder of
  the signature qualifies once it has been pruned to that context;
- the obligation recorded when it was made gives its type, and that type
  does not mention the binders.

Its type's own open metavariables are taken in turn. Each is kept, named
`<variable>.<k>` as in Agda, and ordered with the other variables by the
existing dependency sort. A metavariable that fails a condition stays an
error as before.

Evidence: the `generalization` test pins the reduced `Any`/`map` example
and a use of `map` at a concrete predicate. Pinned Agda 2.8.0 accepts both.
Feature case `ex10_partially_solved_meta` moved from rejected to accepted,
as its specification expects. The lane's stdlib sweep went from 792 to 800
accepted modules with no regressions:
`Data.Tree.AVL.Map.Relation.Unary.Any` and the modules that depend on it,
`Data.List.Sort.InsertionSort` and its properties,
`Data.List.Relation.Binary.Permutation.Propositional.Properties`,
`Data.List.Relation.Ternary.Interleaving.Propositional`, and
`Data.Nat.Primality.Factorisation`.
