# Split constructor fields where the constructor was written

The proof lane found that agx accepted `stuck x = refl` for
`h x (checked false) ≡ false` where pinned Agda 2.8.0 rejects it:

```agda
h : Q → Check → Bool
h x raised = true
h (q (just b)) (checked true) = b
h (q nothing) (checked true) = true
h x (checked false) = false
```

Agda compiles clauses by splitting on the leftmost constructor pattern of
the first remaining clause, and the fields of a split constructor take
its place in the pattern list. After `raised`, the next split is on `x`
(the eta record `Q`) and then on its field `stored`, which comes before
the Bool inside `checked`. `h x (checked false)` is therefore stuck on
`stored x`. agx appended the field patterns of every split to the end of
a row's pending patterns, so it split the Bool first and its case tree
reduced the call.

The fields of a split constructor now replace the constructor pattern at
its position among the row's pending patterns. Patterns for arguments
introduced later are still appended, since those arguments are to the
right. With a plain `Maybe` argument both checkers already agreed.

The owned fixtures `split_order_fields.agda` and `split_order_stuck.agda`
pin the reductions that still hold for closed arguments and the rejected
equation. `./x oracle` checks that pinned Agda accepts the first and
rejects the second with `h x (checked false) != false`, and the check
tests require the same outcomes from agx.
