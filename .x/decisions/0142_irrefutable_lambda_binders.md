# Check irrefutable lambda binders

Keep a parenthesized lambda pattern in its binder slot, alongside ordinary
and typed binders. Check its argument at the expected domain and reuse the
record projections already used by patterns in a function type. Check the
remainder of the lambda in a scope that binds those projections. A dependent
projection keeps the type instantiated at the original argument, including
when that argument is neutral. This follows the pinned Agda manual's
[irrefutable pattern rules](../fixtures/git/agda/doc/user-manual/language/telescopes.lagda.rst).

Require an expected function type and a record with eta equality to be
available when the constructor is checked. Reject repeated names,
irrelevant pattern arguments, and irrelevant record fields. Charge pattern
visits to the existing step budget.

Agda and agx both check the colocated dependent projection law and the
exact `unfold` definition extracted from the pinned `Data.List.Base` fixture
with small equivalent prerequisites. The original `Data.List.Base` now
passes parsing and reaches the existing instance declaration in its
`Data.Nat.Base` dependency.
