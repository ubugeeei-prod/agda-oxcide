# Keep index substitutions acyclic through variable types

In Agda's Issue280, the proposed solution for `C` is `M c`. Its term
never mentions `C`, but the types of both `M` and `c` do. Substituting
would leave no order in which the telescope could bind its variables.

Check the transitive dependencies of the quoted solution in the
current, refined context. Each free level enters the worklist at
most once. Index the current types by de Bruijn index and charge the
checker for each expansion. Use linear scratch in the context size.
The existing direct occurs check still decides rigid cycles. A cycle
through a type blocks the solution and cannot prove emptiness.

Agda 2.8.0 and agx reject the circular pattern at 8:19. With a separate
result type variable, the same constructor may refine that variable
to `M c`. The test checks both forms. The combined semantics, feature,
self-check and rejection tests passed. See the
[paired control](../bench/README.md#index-dependencies).
