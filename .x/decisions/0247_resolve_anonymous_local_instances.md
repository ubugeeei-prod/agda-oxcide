# 0247 Resolve anonymous clause-local instances

Accept both an explicitly typed `_ : T` followed by `_ = value` and an
inferred `_ = value` inside a clause-local instance block. Each anonymous
definition gets a separate checked identifier and no lookup name.
An operation-local callback borrows access to the elaborator long enough
to register the identifier. The candidate retains its checked identifier,
result head, and captured slots. It expires when the local block closes.

A regression case supplies two different instance types from consecutive
anonymous definitions. Another case rejects two matching anonymous
candidates. The colocated Agda example checks that both arguments resolve
and that their inferred values reduce. Top-level typed anonymous instances
still require support for exporting unnamed candidates.

[Corpus and timing results](../bench/history/2026_12_11_anonymous_local_instances/README.md)
