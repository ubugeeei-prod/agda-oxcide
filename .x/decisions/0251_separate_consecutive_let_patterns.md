# 0251 Separate consecutive let patterns

A constructor pattern on the left of a let binding destructures a
single value. Consecutive patterns using the same constructor are
independent bindings. Grouping them as function clauses prevents the
first binding from supplying its names to the second.

Recognize eligible let patterns before collecting clauses for a function
definition. Check the right-hand side and bind the projections in source
order through the existing pattern elaborator. Keep the record eta and
irrefutability checks.

The executable case and colocated Agda witness bind a pair and then
destructure one of its projections with another pair pattern. The
result reduces through both bindings. `JoinSemilattice.∨-monotonic`
also checks the adjacent pair patterns in the pinned standard library.

[Corpus and timing results](../bench/history/2026_12_11_consecutive_let_patterns/README.md)
