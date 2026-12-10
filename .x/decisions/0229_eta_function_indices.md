# 0229 Refine eta-expanded function indices

An expanded function variable can be an index in a constructor equation.
Open the lambdas with fresh variables. Contract the result only when it is
an outer variable applied to exactly those binders in their original order.
Then use the existing variable refinement rules.

This exposes the variable equation used by functional extensionality proofs
when they match `refl` to compare dependent function types. Normalization
does not remove the check that forbids deleting reflexive equations without
K. The tests cover both an equation with distinct families and a reflexive
one. Agda 2.8.0 accepts the colocated example.

[Corpus and timing results](../bench/history/2026_12_11_eta_function_indices/README.md)
