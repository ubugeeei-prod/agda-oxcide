# Reconstruct indexed equations before accepting injectivity without K

The [counterexample](0742_health_index_injectivity.md) has no field
equations. An empty list of successful field checks is insufficient
evidence for a match on indexed constructors. Keep the quick path for
unindexed constructors and certified linear index patterns. At other
indexed constructors, allow a clash to rule a branch out. Before accepting
success, require the existing dependent equation solver to reconstruct
both endpoints and discharge every residual equation.

The solver can compare equal natural literals as closed constructor trees.
This matters for identical uses of a parameterized constructor at zero
and at a variable. Only the former can eliminate the index equation
without K. Ordinary K and strict splits still permit deletion.

The 27 index cases include regressions with and without payloads. The
controls for linear indices, closed indices, enabled K and the pinned
negative probes agree with Agda 2.8.0. Native semantics, owned language
cases, lint and self-checks passed. The [timing control](../bench/history/2026_12_12_rewrite_proofs_and_imports/README.md#indexed-constructor-injectivity)
preserves all 2,099 definitions. The 64-slot bound on symbolic expansion
remains. An unsuccessful reconstruction leaves the split undecided.
