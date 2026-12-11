# Generalize a where declaration under a split

`Codata.Sized.Stream` defines `cantor (l ∷ ls) = zig (l ∷ []) (ls .force)`
and, in its `where` module, `zig` and `zag`, whose signatures mention the
generalizable variables `A` and `i`. agx stopped at the recursive call
`zig (l ∷⁺ zs) (ls .force)` and reported "this implicit argument cannot be
inferred". So did 21 stdlib modules that import it. A self-contained
repro needs no sized types:

```agda
f : Bool → List A → List A
f true l = g l where
  g : List A → List A
  g [] = []
  g (x ∷ xs) = x ∷ g xs
f false l = l
```

After the split, the scrutinee's slot is defined rather than bound.
`Context.meta_term` applies a new metavariable only to the bound slots.
`Generalization.abstract_metas` expected an application to all
`ctx.level` slots, so it did not recognize the metavariable for `A`. The
type of `g` kept the frozen metavariable instead of a hidden argument.
`generalize`, and `Telescopes` for the levels of a parameter, now pass the
number of bound slots. `applied_meta` and `rescope` build the same
application as `Context.meta_term`.

Pinned Agda 2.8.0 accepts the definition above and rejects `g` used at
`Bool`. agx now agrees on both (`generalization` test).

The stdlib sweep goes from 996 to 1,013 modules accepted at the same base,
with no regressions. Newly accepted: `Codata.Sized.Stream`, `Colist`,
`Covec`, and `Cowriter` with their dependants, `Data.Fin.Relation.Unary.Top`,
the `Permutation.Algorithmic` and `Permutation.Declarative` properties,
`Data.Nat.PseudoRandom.LCG.Unsafe`, and `Data.Tree.Binary.Zipper.Properties`.
