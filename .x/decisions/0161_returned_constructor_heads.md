# Compare blocked calls that can return a constructor

When one call is blocked on a metavariable and the other is rigidly stuck
at the same function, inspect the actual arguments that its clauses
return. A saturated constructor of a type without record eta cannot
return the stuck function's head. Compare the application spines in
that case, as for a rigid variable return.

The existing clause traversal checks the full application and permits
only directly returned arguments. A record with eta can compare equal
to a neutral through its fields, so constructor returns of those
records do not permit this inference. A returned application of the
same function also leaves the equation postponed.

This determines the missing proof in `cong (trans _)` when one
result has `refl` as the second argument of `trans`. The other result
can still return a nested `trans`, so that equation alone leaves the
proof open.

The native tests cover both orientations and an eta record where a
reducing choice remains valid. Agda 2.8.0 and agx check the colocated
examples. The pinned standard library moves from the unsolved proof
at `Relation/Binary/PropositionalEquality.agda:80:65` to a separate
pruning problem at line 77.

[Paired native measurements](../bench/history/2026_12_10_returned_constructor/README.md)
