# Read consecutive rewrites and a where block after a layout block

The standard library writes one rewrite per line:

```agda
Any-resp-[σ⁻¹∘σ] (trans σ₁ σ₂) ix
  rewrite Any-resp-[σ⁻¹∘σ] σ₂ (Any-resp-↭ σ₁ ix)
  rewrite Any-resp-[σ⁻¹∘σ] σ₁ ix
  = refl
```

Upstream Agda rewrites with each equation in order, as with
`rewrite p | q`. The clause parser now collects the equations of every
consecutive `rewrite` keyword into one ordered list, before and after an
inline `with` group. The checker already applies that list in order.

A `where` keyword that would start an item now closes the layout block,
like a closing delimiter or `in`. No declaration, clause, or statement
starts with `where`, and upstream Agda closes the implicit block when the
keyword cannot continue it. The `where` block after a `do` block at the
column of its statements therefore belongs to the clause. A `where` that
continues a bind on a deeper line still reports unsupported bind
alternatives.

Parser cases check both forms and the colocated safe Agda example repeats
a rewrite proof with separate keywords. Direct `agx check` runs of the
non-cubical pinned fixtures move the propositional permutation properties,
three of their importers, two agda2hs law modules, and `System.Random` to
later diagnostics. No accepted module changed.

[Agda rewrite](https://agda.readthedocs.io/en/v2.8.0/language/with-abstraction.html#rewrite)
