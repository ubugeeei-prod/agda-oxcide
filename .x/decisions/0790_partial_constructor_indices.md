# Restrict constructor clashes to saturated applications

An index of function type may contain a constructor awaiting fields.
At `dd052f76` the splitter treated different heads as disjoint and
decomposed equal heads even there. This made the missing branch of
PartiallyAppliedConstructorInIndex appear impossible.

Require full field counts on both sides before applying either rule.
Leave equality of functions to conversion. An eta-expanded copy can
still be equal. Distinct partial heads and unequal arguments under the
same partial head provide no proof of emptiness. Agda 2.8.0 reports
`SplitError.UnificationStuck` for the upstream case and
`UnsolvedConstraints` for the reduced same-head absurd clause.

See the [CLI control](../bench/README.md#partial-constructor-indices).
