# Check relevance before decomposing a record binder

Agda 2.8.0 rejected the pinned `test/Fail/Issue2989.agda` with
`SplitOnIrrelevant` at 30:16. At `4f507b7a` agx accepted all 14 definitions.
The nested constructor in a let pattern goes through the record binder
visitor. The ordinary clause splitter has no opportunity to check it.

Use the field binder already aligned with each subpattern. A constructor
cannot split an irrelevant field, even if the result is ignored or the
surrounding argument is irrelevant. Keep the same binder list for alignment
and traversal. Names may still bind the field. Preserve the projection's
relevance on their local definitions, including the existing exception for
proofs in Prop. Without that propagation a let could return the field as a
relevant result. The nested constructor check applies even to proofs.

Agda and agx now reject Issue2989 at the same position. The source tests
cover an alias, a telescope, an irrelevant surrounding argument, a named
field leaking into a relevant result, ordinary projections, a wildcard
and proof-valued fields. The reduced nested constructor test failed before
the fix. The binder, definition, clause and record suites passed after it.
The [paired CLI comparison](../bench/README.md#relevance-in-record-binders)
uses only valid inputs.

The alternative `let record { ... } = ...` syntax in the upstream comments
still fails earlier in the parser. This decision covers constructor patterns.
