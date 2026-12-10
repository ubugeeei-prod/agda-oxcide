# 0255 Preserve hidden patterns in lambda clauses

A lambda with clauses can explicitly match hidden arguments. Inserting
implicit lambdas before examining its clauses consumes those arguments,
so the written hidden patterns see the wrong type.

Give the clause compiler the complete expected type for both
pattern-matching and absurd lambdas. Its normal visibility rules match
written patterns and introduce binders for omitted arguments.

The colocated examples check both explicit hidden patterns and
omission of a hidden argument before an explicit pattern. Both reduce
at concrete calls and check in Agda 2.8.0 and agx.

[Corpus and timing results](../bench/history/2026_12_11_hidden_pattern_lambdas/README.md)
