# Keep consecutive notation parts distinct

In a declaration like `[ x ∈ A ] × B`, two tokens delimit the
last hole. Encode the gap between consecutive parts with a space,
which cannot occur inside a source identifier. Split these groups
when indexing operators and keep the ordinary no-space case free of
an additional array allocation. Consume the next consecutive token
directly, charging a resolver step. It contributes no operand.

Agda 2.8.0 accepts the repeated operator part in `m ⊞ ⊞ n`. Require
both parts in the resolver. All eleven chapter 15 cases now agree,
including scope rejection outside the binding hole, fixity and a
missing trailing argument.
[Measurements](../bench/history/2026_12_12_rewrite_proofs_and_imports/README.md#consecutive-notation-parts)
