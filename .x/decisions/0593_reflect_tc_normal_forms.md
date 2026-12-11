# Reflect normal forms from TC computations

Agda 2.8.0 fully normalises the input to `normalise` even under the
default TC setting. `quoteTC`, `checkType`, and `inferType` also
normalise their results under `withNormalisation true`. A metaprogram
can pattern match on the resulting syntax, including normalised
arguments of a neutral application.

Read back the checked value through the core and encode the normal
form with the existing reflection constructors. Preserve its lambda
shape, as Agda's TC quotation does. Withhold readbacks containing
unresolved metavariables, internal placeholders, neutral interval
applications, or lifted pattern lambdas whose clauses cannot be
reconstructed. Pinned Agda uses the natural literal constructor for
a word literal. Withhold that shape as well, so a `word64` pattern
cannot succeed where Agda rejects it. `unquoteTC` continues to use
the ordinary elaborator to check the reflected term against the
requested type.

The default `quoteTC` needs to recover unreduced syntax after the
argument has already become a value. `reduce` needs weak-head
reduction with the syntax of its arguments intact. Those paths still
withhold their results. Agda's `getType` returns the definition's
type without applying the normalisation setting, so it continues
to withhold it where only its value is available.

The reflection corpus covers inspection under neutral applications,
the transition from `unquoteTC` back to normalised quotation, the
normalised results of `inferType` and `checkType`, a preserved lambda,
and a caught type error from `unquoteTC`. The existing definition
inspection case now passes because `normalise` gives its continuation
a concrete reflected term. Pinned Agda 2.8.0 accepts both cases, and
rejects the fixture that requires the `word64` constructor.

[TC normalisation and standard-library measurements](../bench/history/2026_12_12_tc_normal_forms/README.md)

The [unreduced operand follow-up](0606_quote_tc_operand_syntax.md)
adds capture and replay where checked syntax is available.
