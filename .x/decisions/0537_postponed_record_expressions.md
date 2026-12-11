# Postpone a record expression its fields leave ambiguous

When a record expression has no known type and its written fields match
several records in scope, agx used to reject it at once. Agda's
`guessRecordType` postpones such an expression until its type is known.
agx now does the same. The expression becomes a placeholder metavariable
that waits in the constructor obligations with its scope, fixities, field
notations, and erasure. When the obligation is settled and the type is no
longer a metavariable, the saved expression is checked against it as an
ordinary record expression, including module assignments. If nothing
settles the type, the declaration reports the former diagnostic
("ambiguous record expression: the fields match multiple records").

Only the written field names select candidates, as upstream does. With
exactly one candidate, the record type is still inferred immediately, and
the scope search runs once per expression. The new obligation variant
reuses the postponed lambda's machinery. A mismatch between the placeholder
and the checked record is an internal error. Placeholders are resolved
before postponed equations are retried, as with postponed lambdas.

Evidence: `Categories.Morphism.Isomorphism` stopped at 207:17 on
`helper₁ = record { iso = ⁻¹-iso }`. In that module, `_≅_` and
`IsGroupoid` both have an `iso` field, and the use of `helper₁` in the
clause body fixes its type. The module now checks. Unit cases in
`expression_test.ml` cover waiting in a `where` definition and in an
implicit argument, module assignments, a non-record result, and an
unresolved choice. They also cover a conflicting equation after
resolution. Pinned Agda 2.8.0 gives the same verdicts.
