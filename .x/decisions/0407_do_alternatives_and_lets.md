# Check where alternatives and let statements in do blocks

The standard library uses both remaining forms of do statements:

```agda
just ts ← These.fromThat nd where _ → just t
inj₂ (mfp , opts) ← pure $ go rest nothing (initOptions exe)
  where inj₁ arg → pure (inj₁ (InvalidArgument arg))
let opts = if does (term ≟ "DUMB") …
```

Upstream Agda reads `p ← e where qᵢ → aᵢ` as
`e >>= λ where p → rest; qᵢ → aᵢ`, and `let ds` without `in` as
`let ds in rest`. Each alternative matches the one bound value, so
`suc k → e` is the pattern `suc k`, not two arguments.

A bind followed by `where` is now a `Do_match` that keeps its alternatives
as lambda clauses with one pattern each; a bound name becomes its pattern.
The checker passes `_>>=_` a pattern-matching lambda whose first clause
is the rest of the block, built over the same token intervals, so coverage
and absurd clauses behave as in any extended lambda. A bind without
alternatives keeps the irrefutable path of decision 0382. A `let`
statement is `Do_let`; the checker elaborates its declarations as a local
block around the rest of the block, in checking and inference. `let … in e`
remains an ordinary expression statement. A `where` after an expression
statement and a block that ends with `let` are errors.

Parser cases keep the patterns, the alternatives, both lets, and the
refused forms. Expression cases compare values through both alternatives
and the lets, and reject alternatives that leave a constructor uncovered,
as upstream does with a coverage error. The colocated safe Agda example
checks a do block with lets with upstream Agda and agx. `Data.Trie.NonEmpty`
and `Test.Golden` now stop at a missing builtin module and a typing
diagnostic in an import.

[Follow-up decision for matching binds without alternatives and final absurd binds](0648_check_do_pattern_coverage.md)
