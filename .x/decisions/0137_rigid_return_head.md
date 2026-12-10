# Compare stuck applications using rigid returned arguments

When one application waits for a metavariable and the other is permanently
stuck on the same function, compare their spines if reducing the first could
never return that function at its head. This already holds for functions whose
clauses return constructors. It also holds when every reducing clause returns
a top-level argument whose actual value is headed by a rigid variable.

Track the original arguments through the case tree. A field introduced by
matching and a computed binding both have unknown heads for this rule. A
projection or overapplication also leaves the equation postponed, since it
would require analyzing the result after that elimination. Charge the
traversal to the typing budget and leave non-solving conversion unchanged.

In standard library v2.4, `trans refl q = q` reduces to the second argument.
The rigid head of that argument lets the checker compare the two applications
of `trans` and infer the proof in `cong (trans _)`.
`Axiom/UniquenessOfIdentityProofs.agda` now checks all six definitions.
`Categories/Category/Core.agda` advances to the pending implicit
argument in `Function/Bundles.agda`.

The native regression tests exercise the rigid return and a return that can
reduce back to the original head. The colocated Agda examples type-check
with Agda 2.8.0 in safe mode and with agx. The latter rejects the new
`cong (trans _)` example at the baseline revision.

General head analysis for mixed clause outputs and overapplication remains
open. The [paired benchmark](../bench/history/2026_12_10_rigid_return_head/README.md)
records the local timing and allocation results.
