# Check record patterns bound in do blocks

`Effect.Monad.State.Transformer` binds a pair in a `do` block:

```agda
do (s , f) ← StateT.runStateT mf s
   (s , x) ← StateT.runStateT mx s
```

Agda reads `p ← e` followed by the rest of the block as
`e >>= λ where p → rest`. The concrete tree now keeps such a statement as
`Do_match` with the written pattern, its arrow, and the bound expression.
A single name or wildcard remains `Do_bind`, so the existing variable path
and its constructor check are unchanged.

The checker passes the continuation to `_>>=_` as a lambda whose binder is
the pattern. It reuses the irrefutable binder check: a constructor of a
record with eta takes the value apart by projections, and every other
pattern is refused. A pattern-matching lambda over a record with eta is
definitionally that projection lambda, so the accepted cases agree with
upstream Agda. Binds with `where` alternatives, `let` statements, and
patterns of other datatypes remain diagnostics.

Parser cases check the pattern span, arrow, and value of parenthesized and
applied patterns. Elaboration cases accept a swapped record and reject a
`Maybe` constructor. The colocated safe Agda example checks with upstream
Agda and agx. Direct `agx check` runs of the non-cubical pinned fixtures
accept `Effect.Monad.State`, `State.Indexed`, `State.Transformer`,
`Effect.Monad.Writer`, `Writer.Indexed`, and `Writer.Transformer` in
addition. No accepted module changed.

[Agda do-notation](https://agda.readthedocs.io/en/v2.8.0/language/syntactic-sugar.html#do-notation)
