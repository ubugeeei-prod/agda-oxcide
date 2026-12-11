# 0323 Compare fixed forwarded arguments

When one application waits for a metavariable and an application of the same
function is blocked on a rigid value, the case tree can establish that no branch
would reduce to the rigid application. This lets conversion try equating the
arguments of both applications.

A branch that returns an input may now contribute that evidence when both
applications pass the same input at that position. The returned input must be
rigidly blocked on a different definition, and the result of the rigid call must
have an inductive datatype. The input equality check never assigns metas. A
function or eta record result can have equal values with different heads.

This covers the empty-prefix branch of list append in
`Data.List.Relation.Unary.Any.Properties` at 485:53. The suffix is the same
blocked call to `cartesianProductWith` in both applications. The pinned fixture
now reaches an unsolved argument at 690:3. When the suffix is free, taking the
empty prefix and returning the entire target remains another solution. When a
reducing branch can return the same blocked call, the comparison stays
postponed.

The colocated Agda example exhibits the inferred prefix and an alternative
solution for a free suffix. Native tests check both equation orientations and
verify that a reducing solution stays available when the suffix is free. Agda
2.8.0 also accepts the minimized fixed-suffix example and rejects the
free-suffix and recursive examples with unsolved constraints.

The [compatibility replay and performance samples](../bench/history/2026_12_11_fixed_forwarded_arguments/README.md)
record the diagnostic progression and the cost on accepted controls.

[Agda 2.8.0 injectivity and constructor-headedness](https://hackage-content.haskell.org/package/Agda-2.8.0/docs/Agda-TypeChecking-Injectivity.html)
