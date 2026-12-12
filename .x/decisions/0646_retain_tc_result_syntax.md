# Retain checked syntax through TC continuations

Agda 2.8.0 preserves the checked term returned by `unquoteTC` and
`returnTC`. An ordinary `quoteTC` in a subsequent continuation can
distinguish an unreduced addition from the literal with the same value.
The checker still uses the evaluated value for conversion.

Carry the checked term and its environment alongside the result in the
TC interpreter. A continuation binds the operand to the identity of its
new environment cell. This keeps independent bindings distinct even
when their values are equal. Partial `quoteTC` and `returnTC` continuations
can receive the operand directly. Both kinds of capture share the existing
bounded history for the current metaprogram.

When reflecting a term, substitute recorded operands for TC bindings and
translate lexical variables by environment identity. Track the enclosing
binders during substitution to keep the resulting de Bruijn indices in
scope. Charge the walk to the checker budget. A missing binding or an
unrepresentable term still leads to the existing withheld reflection.
Ordinary function evaluation can still erase syntax before quotation.

The result passes through `catchTC`, `inContext`, and `withNormalisation`.
A normalising `quoteTC` reads back the value. `extendContext` keeps its
value-based escape check, corresponding to Agda normalising its result
before moving it out of the extended context (`tcExtendContext` in
`Agda.TypeChecking.Unquote`).

The regression checks a direct round trip, separate forms for equal
values, `returnTC` in a recovery branch, explicitly normalised quotation,
and the indices of an ambient variable and a lambda-bound variable.
Pinned Agda 2.8.0 and agx accept all five behaviours. Before the change,
agx refused the first quotation when the metaprogram inspected its shape.

[TC round-trip and standard-library measurements](../bench/history/2026_12_12_tc_result_syntax/README.md)
