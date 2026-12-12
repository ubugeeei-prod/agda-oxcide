# Check reflected projection chains with the written copattern planner

Extend decision 0613 to projection-only clauses with empty telescopes.
Resolve the reflected names and check their visibility. Use the field
identities in the same planner as written copatterns, including nested
records, coverage, field order, body checking and termination. Mixed
argument and projection patterns still need a translation that preserves
telescope numbering.

A withheld quote can be consumed by an empty-telescope clause in the
original environment. Reflect its stored term again and recheck it at
the field type. Never expose the readback to metaprogram inspection.
Reject a changed context or a term that cannot be reflected.

The pinned StrictEquiv generator applies this to the two directions of
a Glue path equivalence. To compare a reconstruction to its argument,
check the prim^unglue head, parameters and original element, then compare
the side on every face. Infer the six hidden prim^glue arguments from
the expected Glue type before checking the restricted side. Inference
from that side alone left metavariables at the endpoints.

Agda 2.8.0 and agx compute four through a generated nested projection
of a quoted beta redex, and reject a missing field and a string in place
of a natural. Both accept a Glue round trip and reject changing its
endpoint to an unrelated value. Univalence now reaches a nested
copattern boundary in EquivContr.
[Control timings](../bench/history/2026_12_12_rewrite_proofs_and_imports/README.md#generated-projections-and-glue-reconstruction)
