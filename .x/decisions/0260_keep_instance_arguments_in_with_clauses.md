# 0260 Keep instance arguments in with clauses

Introduce omitted hidden arguments before elaborating a with-expression
or rewrite. This puts a trailing instance from the function's type in
scope for the expression. Other omitted arguments are introduced by
the ordinary clause compiler.

Keep instance visibility when building the auxiliary telescope.
The auxiliary's clauses can then use the same instance during search.
The source argument order and visibility still guide alignment of the
written with patterns.

The colocated proof uses an omitted irrelevant instance in both the
with-expression and a resulting clause. The call reduces through
both uses in Agda 2.8.0 and agx.

[Corpus and timing results](../bench/history/2026_12_11_with_instances/README.md)
