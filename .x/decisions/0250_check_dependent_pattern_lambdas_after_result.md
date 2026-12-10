# 0250 Check dependent pattern lambdas after the application result

A pattern-matching or absurd lambda needs an expected type before
compiling its patterns. When a dependent function application supplies
such a lambda and its function arguments have unknown result types,
use the same typed placeholders as for operator sections.

The expected result can determine the source and target types of an
inverse before its forward map, backward map, and laws are checked.
Each placeholder is equated with the checked argument in the original
typing context. Clause compilation still checks constructor types and
coverage.

The colocated witness constructs both maps and both equality laws with
lambda clauses. Its backward map reduces on a concrete argument in both
Agda 2.8.0 and agx.

[Corpus and timing results](../bench/history/2026_12_11_deferred_pattern_lambdas/README.md)
