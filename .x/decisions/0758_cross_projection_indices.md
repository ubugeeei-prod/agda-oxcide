# Refine equal fields reached through different projections

The [index mutation controls](0752_index_mutation_controls.md) led to a
missing positive case. Matching `refl` on `right p ≡ left q` can determine
one field of a pair. Requiring both sides to project the same field left
this equation stuck. Agda 2.8.0 also accepts `left p ≡ Other.fst q`
when the two records have distinct types but both fields are naturals.

Keep the existing rule for matching projections of convertible records.
For different projections, allow refinement between distinct slots when
both records are parameterless eta products. Check each projection against
its own record. Each binder and constructor field must be relevant and
unerased. Require each field type in both constructor telescopes to be
a bare global name and the selected names to coincide. In particular,
replacing a field preserves the types of all later fields. The traversal
charges a checker step for each field. Refine the later slot, preserving
its other projections, and leave subsequent equations to the ordinary
index checker.

Pinned Agda with `--double-check` and agx accept the swap, the opposite
orientation and the example with distinct record types. They reject
equating the untouched fields, matching the same equation twice without
K and splitting a record without eta. The negative dependent-field example
fails earlier in agx, at the split. Agda proceeds and rejects its body.
Extending the rule to dependent records would require accounting for how
each later field's type changes under substitution. Refining two different
fields of the same slot also remains open.

The 38 index cases, clause and record suites and both differentials pass.
The changed implementation has 252 automatic mutation sites. The adjacent
suite detects 173, with 79 surviving, no exclusions and no timeouts.
This inventory differs from the 236 sites in the earlier measurement.
[Paired timings](../bench/history/2026_12_12_cross_projection/README.md)
use workloads with matching outcomes.
