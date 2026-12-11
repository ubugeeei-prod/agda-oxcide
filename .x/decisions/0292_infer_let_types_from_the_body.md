# 0292 Infer let types from the body

The body of a `let` can determine the type of an inferred local definition.
For example, using a list of polymorphic identity functions as a list of
natural-number functions determines the omitted element type.

Use the existing deferral for local declarations while checking the
`let` body. The enclosing declaration still settles the type obligations
of the local definitions, even when the body never uses them.

[Corpus and timing results](../bench/history/2026_12_11_inferred_let_types/README.md)
