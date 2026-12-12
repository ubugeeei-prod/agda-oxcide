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
