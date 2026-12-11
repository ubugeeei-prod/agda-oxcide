# 0305 Skip unused signature sorts

A definition signature checks its domains and codomain as types. Its
caller only uses the resulting type, so skip computing the sort of its
outer function types. This avoids equating a codomain level with an
outer metavariable that cannot refer to one of its indices.

Type expressions used as terms and declarations that request a sort
still compute and check it. For example, the sort of a function type
whose result universe depends on a natural number remains `Setω` and
does not fit `Set₁`.

This extends [decision 0100](0100_levels_bound_in_a_signature.md), which
only handled binders of type `Level`.

[Source checks, corpus and timing results](../bench/history/2026_12_11_unused_signature_sorts/README.md)
