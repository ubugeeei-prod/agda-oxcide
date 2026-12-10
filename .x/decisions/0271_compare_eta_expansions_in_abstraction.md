# 0271 Compare eta expansions in abstraction

Conversion can quote a function as a lambda applied to each of its own
arguments, while a goal quotes the same checked function without those
lambdas. With-abstraction and rewrites now recognize that equality when
matching the quoted expressions.

Peel leading binders and match their final applications in order. The
remaining function must be independent of the removed binders, and its
indices are lowered together. Irrelevant binders keep the structural match.
The colocated source proof exercises two binders in a list fold. The source
test rejects an attempted match when the function still uses a binder.

[Corpus and timing results](../bench/history/2026_12_11_eta_rewrite/README.md)
