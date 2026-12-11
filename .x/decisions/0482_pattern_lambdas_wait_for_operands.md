# Let a pattern lambda wait for the operands that settle its type

agx rejected `Any (λ{ (wrap x) → x ≡ x }) t` when `Any` takes
`{V : Value}` before the lambda, and `t : Tree V` is what solves `V`.
The auxiliary function of a pattern lambda is checked once, against its
type at that moment. The domain `K& ?V` was not a bare metavariable,
so `check_application` did not delay the lambda. Its clauses then left
metavariables over `?V` that no later operand could reach, and agx reported
an unsolved implicit argument. Pinned Agda 2.8.0 accepts the term.

Two changes let the lambda wait:

- In `Heads.check_application`, a lambda with clauses now also waits when
  its domain mentions any metavariable. A delayed operand is checked after
  the result is compared and the eager operands are checked, and is still
  checked if its type stays open. The check therefore changes order, but
  it never skips a check.
- A type written as such an application went through `infer`, which
  checks operands in order. `Expression.check_type` now checks an
  application with a pattern-lambda operand against a fresh metavariable
  type. That uses the delaying path, and the sort is read from the
  result as before.

The `heads` test pins the body form and the signature form, and a
rejection in which the domain is never determined. Pinned Agda 2.8.0
gives the same outcomes. `Data.Tree.AVL.Indexed.Relation.Unary.Any.Properties.Lookup`
now reaches line 99, where a with-abstraction over the auxiliary function's
captured generalized variables fails. That failure remains open. One
pinned agda-categories rejection message changed metavariable number.

Measured with the lane's stdlib sweep: 792 accepted modules before and after,
with no regressions.
