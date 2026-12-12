# Check projected endpoints of paths into records without eta

A copattern clause gives the checker a projection for each field. Compare
those projections with the corresponding endpoint projections in field
order, including for records that disable eta and constructor matching.
Keep the existing lazy computation of the record. A path given as a
whole value still has to meet its endpoints by ordinary conversion.

With Agda 2.8.0 and agx, projecting a line from the reconstruction of a
record to the record itself succeeds. Adding a successor to the projection
fails at zero, as does returning the original record as a whole. The
pinned Isomorphism module now checks all 117 definitions. Coinductive
record paths remain unsupported pending a productivity argument.

[Corpus evidence](../bench/history/2026_12_12_rewrite_proofs_and_imports/README.md#record-paths-without-eta)
