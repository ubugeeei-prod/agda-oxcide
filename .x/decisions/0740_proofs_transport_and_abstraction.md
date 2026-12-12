# Prove rules for function transport and elaboration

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

## Dependencies of generalizable variables

In [0728](0728_unnamed_variable_dependencies.md) an open parameter must
be registered before the variable that uses it. Model the unsolved
parameters by consecutive IDs in registration order, as in the existing
`abstract-metas` operation in `elab/generalization.agda`.

For an initially scoped binder type, `resolve` and `dependencies` prove
that abstraction produces a type with only in-scope variables exactly
when all dependencies are available in the preceding prefix.
`extension` proves that registering further parameters preserves the
result. This assumes an order and leaves the actual choice of order
to the implementation.

Agda 2.8.0 and agx also check the concrete examples in `Unnamed`.
`ordered` supplies the two inferred arguments before their owner and a
later independent argument. `solved` supplies only the owner after the
two arguments have been specialized.

## Automatic record eta

[0727](0727_guarded_record_eta.md) uses the positivity graph's loop
label to infer eta for an inductive record. In `elab/positivity.agda`,
`AutomaticEta.automatic-record` characterizes this test for a finite
collection of recursive walks with no unused edges. It succeeds exactly
when every walk has at least one guard and no violation of strict
positivity. In particular an empty collection succeeds, and a second,
unguarded path can prevent eta even if the first path is guarded.

Agda 2.8.0 and agx check the result using the existing six occurrence
labels and their semiring operations. Proving that graph closure computes
the sum of all relevant walks is separate work. Explicit directives and
coinductive records use separate rules.

## Applying explicit arguments

The existing telescope model in `elab/expression.agda` counts explicit
and hidden binders in a consumed prefix. The empty telescope alone does
not settle what happens when hidden binders follow the last argument.
Use the total number of explicit binders as the arity.

Agda 2.8.0 and agx check three laws. `consume-size` accounts for each
consumed binder by a written argument or an inserted metavariable.
`Application.overflow` proves failure exactly when the arity is exceeded.
`Application.in-stages` proves that after a successful first application,
applying another group to the remaining telescope gives the same total
consumption or failure as applying both groups together. These statements
cover visibility and counts only. They leave named arguments, instance
search and expected-type constraints to the executable checks.
