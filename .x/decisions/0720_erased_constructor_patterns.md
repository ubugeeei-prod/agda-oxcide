# Check erased constructor patterns per clause

Decision 0533 left matching a quantity-zero constructor in run-time
mode. The case tree alone cannot decide this mode. For example, after
matching the only live constructor, a wildcard reaches only the erased
branch but must still reject an erased right-hand side.

Record the match on the row when resolving the constructor against
the scrutinee. Enter compile-time mode for the selected clause,
including its local declarations and with-functions. A split on an
erased argument can proceed at compile time if every row demanding
that split already matched an erased constructor. Preserve the
run-time checks for other rows. This does not change the evaluator.

Agda 2.8.0 and agx agreed on 14 probes (8 accepted and 6 rejected),
including a nested match, an erased variable, a wildcard reached only
in the erased branch, ill-typed bodies, sibling clauses and subsequent
splits. Chapter 35 now accepts the erased constructor example and
continues to reject its construction at run time.
[Measurements](../bench/history/2026_12_12_rewrite_proofs_and_imports/README.md#erased-constructor-patterns)
