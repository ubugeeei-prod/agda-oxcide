# Prove transport at independent levels and relevance of abstraction

## Function transport

Model the two levels retained in [0729](0729_closed_function_transport_levels.md)
as independent parameters of `TransportFunction` in `core/eval.agda`.
The level of each component is fixed along the line. The Pi type lives
at their join. Separate operations for the two levels ensure the filler
transports in the domain and the result transports in the codomain.

Assuming each operation satisfies transport on a true face, `pi-on-face`
proves pointwise agreement with that rule for dependent functions.
`pi-arrow` removes the final cast on nondependent arrows while retaining
both transports for varying lines. Under constant transport for each
component, `pi-constant` then recovers the original function pointwise.

Agda 2.8.0 and agx check the safe specification. The correspondence
between retained binder levels and the sorts inferred by the elaborator
remains a separate implementation refinement question.

## Irrelevant with-expressions

[0734](0734_irrelevant_projections_and_with.md) refuses a generated
type that would use an irrelevant with-expression. In
`elab/abstraction.agda`, consider a single such expression and a list of
types including the goal. Every original type excludes the fresh
placeholder. The test scans the generalized types for that placeholder.

* `reject-iff` characterizes rejection by an index and a path to the
  expression in the original type at that index.
* `plug-accepted` proves that substituting any term for the placeholder
  leaves all accepted types unchanged.
* `accepted-iff` shows that the test passes exactly when generalization
  preserves the original list.

Agda 2.8.0 and agx check these proofs for syntactic occurrences in the
existing term model. Multiple expressions, conversion and binder
reordering remain outside the model. Passing this test alone cannot
establish that the auxiliary function is well typed.
