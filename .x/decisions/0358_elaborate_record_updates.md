# Check ordinary record updates

`record old { field = value }` retains the type of `old`, including its
parameters. The parser keeps the base expression and written field
assignments with their original spans. An application in the base needs
parentheses. The update body accepts unqualified assignments and an empty
list. These choices follow the Agda 2.8 record update grammar and semantics.
[Agda 2.8 record updates](https://agda.readthedocs.io/en/v2.8.0/language/record-types.html#record-update)

The elaborator checks the base against a known expected type. It infers the
base type when the expected type is unknown. It uses that same record type to
check the replacements in field declaration order. An omitted visible field
projects from the base and is checked against the updated dependent field
type. Omitted hidden fields get fresh inference goals, and omitted instance
fields go through instance search. The usual relevance rules also apply to
inherited projections. A missing erased hidden field still requires a
solution.

A variable base uses its existing slot. Other bases get an anonymous local
definition in elaboration and a typed auxiliary containing a `Bound` node in
the checked term tree. Evaluation shares that bound value across projections.
Registering the auxiliary with the current termination group accounts for
recursive calls in both the original value and the replacements. The parser's
nesting limit, the elaborator's checking and evaluation budgets, and the core
global count limit apply to the added paths.

The colocated Agda equations establish observable reduction for retained and
replaced fields, inferred indices and instances, and descending recursion.
Both Agda 2.8.0 and agx check these equations. Negative oracle probes also
agree on a dependent-type mismatch, incompatible record parameters, a
nondecreasing recursive call, a visible irrelevant projection, and an
unsolved erased implicit field.

At the pinned upstream revisions, `Text.Regex.Base` moves from a syntax
diagnostic at 58:24 to a successful check with 35 definitions.
`Cubical.Data.Int.Divisibility` proceeds past its update at 353:27 and still
fails in `Cubical.Foundations.Prelude` at 134:29. The fixture conformance suite
pins both outcomes. The [paired CLI replay](../bench/history/2026_12_11_record_updates/README.md)
checks the cost of ordinary record code on the existing entrypoint.
