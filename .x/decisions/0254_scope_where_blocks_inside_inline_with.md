# 0254 Scope local where blocks inside inline with clauses

An inline `with pattern ← expression` elaborates its right-hand side
after the pattern has been checked and bound. Its local `where`
declarations belong to that continuation, so they may refer to variables
bound by the inline pattern.

Keep the existing local block on the inline continuation and elaborate
it when the final match reaches the body. A colocated example refers
to the value bound by the inline pattern from a local definition and
checks the resulting reduction. Ordinary parent with-clauses still
need support for distributing their local scope to separate clauses.

[Corpus and timing results](../bench/history/2026_12_11_inline_with_where/README.md)
