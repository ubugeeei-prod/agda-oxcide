# Infer a path from a line and check both endpoints

At `c2b54f2a` the Cubical corpus checks two modules out of 1,091.
Of the 1,089 rejections, 892 name the implicit path in `compPathP` at
`Foundations/Prelude.agda:246`. The path application is blocked on the
unknown path. Waiting for the path to be solved leaves the only equation
that can solve it postponed.

For an equation `?p @ i = q @ r`, require the newest interval variable
on the flexible side and earlier variables as its context. Abstract the
neutral application intact using ordinary pattern assignment. Keeping
the path eliminator allows the right side to compute when substituting
each endpoint, including when the point is a connection like `k ∧ i`.

Run the assignment and both endpoint checks in a single unification
trial. The initial experiment installed the solution before checking
its boundaries. On a mismatch, typed conversion could retry with the
incorrect assignment and accept a path from X to Y as a loop at X.
The new regression in `elab_test.ml` checks the line and rejects the
loop, as pinned Agda 2.8.0 does. A delayed endpoint also rolls back.
More general non-pattern applications remain postponed.

The two pinned conformance samples now pass the compositions and
dependent J in Prelude, reaching the copatterns of a path into a pair
at line 493. [Timing control](../bench/history/2026_12_12_rewrite_proofs_and_imports/README.md#path-inference)
