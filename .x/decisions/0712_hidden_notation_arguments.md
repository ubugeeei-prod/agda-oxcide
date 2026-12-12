# Preserve hidden arguments of a syntax declaration

Keep visibility, parameter label, bound variables and body together for
each argument. A label selects the target parameter when the notation
is applied. Only the variables and body occupy holes. Resolve the
label to a string in the declaring module so imported notations never
read a token index from another source.

Pinned Agda 2.8.0 accepts positional and named implicit holes, instance
holes delimited by ⦃ and ⦄, and a lambda inside a hidden argument.
It rejects double ASCII braces here and parentheses around the hidden
lambda. An unknown parameter label fails at application. The checker
agrees, including on a wrong result for a well-formed application.

The chapter 15 implicit hole now passes. Cubical.Functions.Logic gets
past parsing to an imported square endpoint mismatch.
[Measurements](../bench/history/2026_12_12_rewrite_proofs_and_imports/README.md#hidden-notation-arguments)
