# 0283 Infer divisors in blocked remainders

When one application of a function is blocked on a metavariable and the
other is stuck on a rigid input, conversion can compare their arguments
if none of the first application's reductions can return the same stuck
head. A fully applied, verified division or remainder helper with a
literal accumulator has this property when it is called from a different
head. Its clauses keep that accumulator literal and either return a
natural or stay on the helper.

Visit the body of an applied erased lambda at a case-tree leaf. This
covers the erased nonzero witness in the standard library's remainder
operator. Keep an arbitrary accumulator or a partially applied helper
outside the fixed-result rule.

[Corpus and timing results](../bench/history/2026_12_11_blocked_remainders/README.md)
