# Prove a missing case empty by splitting what the clauses split

Superseded by [0615](0615_choose_coverage_splits_as_upstream.md): upstream
does not backtrack over missing cases, and the search below them accepted
a definition that Agda 2.8.0 rejects.

`Data.Integer.Properties` defines

```agda
*-cancelʳ-≤-pos : ∀ i j k .{{_ : Positive k}} → i * k ≤ j * k → i ≤ j
*-cancelʳ-≤-pos -[1+ m ] -[1+ n ] +[1+ o ] (-≤- n≤m) = …
*-cancelʳ-≤-pos -[1+ _ ] (+ _)    +[1+ o ] _         = …
*-cancelʳ-≤-pos +0       +0       +[1+ o ] _         = …
*-cancelʳ-≤-pos +0       +[1+ _ ] +[1+ o ] _         = …
*-cancelʳ-≤-pos +[1+ _ ] +0       +[1+ o ] (+≤+ ())
*-cancelʳ-≤-pos +[1+ m ] +[1+ n ] +[1+ o ] (+≤+ m≤n) = …
```

No clause covers `i = +0`, `j = -[1+ _ ]`. agx reported that case missing.
Pinned Agda 2.8.0 accepts the definition. Its `-v tc.cover:20` trace
(collected by the unification lane) shows how. At `i = +0`, `cover` splits
`j` first. The `j = -[1+ _ ]` branch ends in "Missing case", so `cover`
returns to that node and splits the next blocking variable, `k`. Below
`k = +[1+ o ]`, the proof `+0 ≤ -[1+ _ ]` has no constructor, and every
other value of `k` makes `Positive k` empty.

agx checks the right-hand sides while it builds the case tree, so it cannot
undo a split that it has already compiled. It already had a narrower
fallback for an uncovered case: `Clauses.prove_empty_branch` split one
variable that a discarded clause constrains and required every branch to
have an empty argument. That fallback now searches more deeply. When a
branch is not yet empty, the fields that the discarded clauses constrain
through the same constructor become candidates as well, and the search
continues for up to `empty_proof_depth = 2` further splits. In the example,
it splits `k` into `pos n` and `negsuc _`, then `n` into `zero` and
`suc o`, and each leaf has an empty argument. This builds the same split
tree as upstream, reordered below the uncovered case. Decision 0467 proves
that any choice of split column keeps coverage sound.

Only the first split may refine an indexed argument. Without this
restriction, the search also accepted the definition without its absurd
clause `+[1+ _ ] +0 +[1+ o ] (+≤+ ())`: after `k` and its field, it split
the proof and found its `ℕ` field empty. Agda 2.8.0 rejects that definition
and reports the case `+[1+ _ ] +0 +[1+ _ ] _` missing. The search is bounded
by the depth and by the checking budget.

Evidence: a self-contained `clauses` test reproduces each of the four
outcomes below. Pinned Agda 2.8.0 agrees on all four:

- accepted: the uncovered case `pos zero`, `neg _` proven empty through `k`
  and its field;
- accepted: the same definition with an indexed proof and an absurd clause;
- rejected: a missing case `pos (suc _)`, `pos zero` that has a value;
- rejected: the same case when it is empty only through a split of the
  indexed proof after the splits of `k` and its field.

Removing any one clause of `*-cancelʳ-≤-pos` is rejected by both Agda and
agx. The `ch25` features, the rejected coverage fixtures, and the
conformance shards pass. The stdlib sweep went from 956 to 966 modules
accepted, with no regressions: `Data.Integer.Properties` and nine modules
that import it. The pinned conformance expectation for
`Data.Rational.Unnormalised` now stops at the termination of `*-inverseˡ`
in its properties.

Open question: upstream's search chooses among the blocking variables at
every node of the tree. agx searches only below an uncovered case, so a
definition whose upstream proof needs a different split order higher up,
or deeper splits, is still rejected.
