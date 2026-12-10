# 0219 Keep outer universe levels when dropping a binder

A function's codomain sort lives under the argument binder. Its universe
level can move to the outer scope only if it does not mention that
argument. The previous check quoted the level for a dependency check,
then quoted and evaluated it again in a context with a dummy binder.

The level of a bare rigid variable is absolute. It remains valid in
the outer scope when its position is below the binder being dropped.
A forced metavariable with an empty spine has no reference to that
binder. Check both cases and maxima made only of those atoms without
allocation, then return the same value. For other shapes, quote once,
check the binder occurrence, and reuse that term when evaluating in
the outer context.

The executable case covers an outer maximum and an applied flexible
level that depends on the dropped binder. The colocated Agda examples
check both sorts. The corpus comparison also checks that the change
preserves every acceptance and rejection outcome.

[Scaling and upstream comparison](../bench/history/2026_12_11_flat_level_strengthening/README.md)
