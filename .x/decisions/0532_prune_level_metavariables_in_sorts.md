# Prune the level of a sort that a metavariable is solved to

Pinned Agda 2.8.0 accepts

```agda
postulate P : {B : Set₁} {R : Set₁} → (B → R) → Set

x : Set
x = P (λ A → A → A)
```

Using `A` as a type equates `_B` with `Set (_l A)`. The level is a fresh
metavariable in the lambda's context, so it may mention `A`, which is not
in scope of `_B`. Upstream's occurs check prunes `A` from `_l`, solves
`_B := Set _l′`, and the type `Set₁` of `_B` then gives `_l′ := lzero`.
agx postponed the equation and reported `_B` unsolved. With `R : Set₂`,
Agda reports `Set₁ != Set₂`.

`Unify.restrict_datatype_arguments` already pruned the flexible arguments
inside rigid datatype applications this way. It now also follows a
universe, `Prop`, or strict sort on the right-hand side and the atoms of a
level maximum. A frozen metavariable still waits, as before.

`Relation.Nary` needs this at `_⇒_ = liftₙ 2 _ (λ A B → A → B)`. The
lambda makes `_bs .fst` a universe. That is the argument that
[0531](0531_argument_heads_in_injectivity.md) needs before it can
invert `Arrows`.

Evidence: a `unify` test covers the universe, `Prop`, and level-maximum
cases and the frozen case. A `metas` test pins the program above and its
`Set₂` rejection.

The stdlib sweep gained `Relation.Nary` and `Data.Wrap`, with no
regressions. The feature case `ch23_withabstraction/ex23_abstraction_equality`
is now accepted, as by Agda, and `ch29_sort_system/ex15_unknown_sort` now
reports its unsolved sort at the column Agda reports.
