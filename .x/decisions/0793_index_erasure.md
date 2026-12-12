# Check run-time availability before refining an index

At `5056ebcc` splitting on reflexivity could replace a run-time
variable with a term that read an erased argument. Issue4195 reads
the outer variable under addition. Issue4986b reads two erased lambda
binders in swapped order. Both require a stuck split in Agda 2.8.0.

Share the quantity traversal for inferred solutions in Metas. Index
solutions must also account for local variables, including binders
introduced by the solution itself. Keep erased lambdas intact during
eta contraction. Preserve the existing argument checks under applications,
so a function may still receive an erased variable at an erased position.
An unresolved quantity check cannot justify a run-time substitution.
When either variable could be solved, prefer solving the erased one.
Compile-time definitions and erased slots permit erased solutions.

The former build dependency from Metas to Indices was unused. Reverse
it for the shared traversal. The source tests cover both binder orders
in the failing upstream examples, ordinary run-time and erased function
arguments, compile-time use and a single erased lambda. No change is
made to the separate policy for inferred metavariable solutions.

See the [paired Enum check](../bench/README.md#index-erasure).
