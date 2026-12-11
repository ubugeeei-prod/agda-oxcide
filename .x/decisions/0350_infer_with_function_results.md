# Infer with-function results from the branches

A local signature can leave its result type for inference. With-abstraction
transports the result along with the arguments, so an unsolved result can
appear in the generated telescope. In
`Data.List.Membership.Propositional.Properties.f′`, checking the branches
determines the result of `f′ : ℕ → _`.

Check a determined telescope before elaborating its clauses. When the
kernel encounters an unsolved metavariable, use the provisional signature
to elaborate the branches, settle their constraints, and recheck the
resolved telescope before installing the auxiliary tree. A remaining
metavariable or a malformed telescope is a typing error.

Check with-expressions for free parameters of an enclosing definition.
They remain fixed in the auxiliary telescope. The Agda oracle rejects a
with-expression that reduces to one of those variables.

The colocated specification proves a reduction through the inferred
result. Executable cases exercise a successful inferred result, a branch
returning the wrong type, a result left unsolved, and a with-expression
that is a free parameter. The pinned propositional membership properties
module checks all 147 definitions.
