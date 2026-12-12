# Infer a missing function type for a let binding

In a let declaration with an underscore signature, a variable or
wildcard argument plays the same role as a lambda binder. Refine a
flexible target to a Pi of the argument's visibility using the
lambda checker's operation. The clause checker still checks the
body and the enclosing expression must settle the new metavariables.
Do not guess a named parameter or turn ordinary top-level clauses
into inferred functions.

Agda 2.8.0 and agx agree on unary, binary and hidden arguments,
types determined by use, and computation. They reject unused
ambiguous types, recursion and conflicting argument or result types.
The three variants in chapter 10 now check together.
[Measurements](../bench/history/2026_12_12_rewrite_proofs_and_imports/README.md#let-function-types)
