# Check the domain of a constructor clash

At `e9223510` an unresolved equation between types could be followed
by a constructor clash at the disputed type. This accepted four
invalid absurd clauses from the [rejection survey](0773_proof_rejection_oracle.md).
For example, matching heterogeneous reflexivity first compares two
types and then two elements. The elements may use distinct constructors
precisely because they belong to different types.

Follow the datatype-head check in Agda 2.8.0's
`Agda.TypeChecking.Rules.LHS.Unify.dataStrategy`. Replay the telescope
only when a blocked index has successors. Instantiate the solved prefix
and use fresh rigid variables for the rest. A variable domain cannot
justify a conflict. A datatype head can, even when its own indices are
unknown. Requiring conversion of both concrete domains instead caused
the valid first two definitions of Issue292d to fail. An independent
later equation must still be able to rule out the constructor.

The [rejection suite](../fixtures/upstream_rejected.tsv) now covers
Issue292, Issue292c, Issue292e and Issue1435-helper-absurd. The native
suite and Agda 2.8.0 oracle both passed 381 rejections. The separate
Issue1435-helper fixture reports the same blocked equation one clause
earlier in agx. It checks the absurd clause at 27:29 immediately.
Agda postpones its emptiness constraint and reports the explicit
reflexivity pattern at 28:29. Keep the exact agx diagnostic pinned.

This change concerns datatype indices. Decomposing a dependent record
inside a single index still needs its own treatment (Issue2721).
See the [CLI measurements](../bench/README.md#symbolic-index-domains).
