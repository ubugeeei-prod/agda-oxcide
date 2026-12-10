# 0278 Expose trailing instances to where definitions

Clause bodies can omit trailing hidden arguments. If a clause has a
`where` block, introduce those arguments before elaborating its local
definitions. Otherwise the body obtains the omitted instance only after
the local definitions have already been checked.

Reuse the existing introduction rule for with-abstraction and rewrites.
The colocated exercise has a local definition whose only evidence is the
omitted, irrelevant instance parameter. Its result computes by
reflexivity.

[Corpus and timing results](../bench/history/2026_12_11_where_instances/README.md)
