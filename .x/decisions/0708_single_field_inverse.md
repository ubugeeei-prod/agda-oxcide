# Infer the inverse of a single record projection

When ordinary solving has stopped at `?g (r .key) = r`, eta determines
the answer for a record with one relevant field. Look up the projection
in the session, verify the record and field against the current core,
then pass the reconstructed constructor to ordinary pattern assignment.
The existing inverse abstracts the argument and checks scope. Skip
equations waiting for a guard, and keep frozen metas unchanged.

Agda 2.8.0 and agx both infer the inverse for a single natural number
field. Both reject the same application with eta disabled or a second
natural number field. Cubical.Categories.Category.Base now checks all
61 definitions, including the equivalence at line 136.
[Measurements](../bench/history/2026_12_12_rewrite_proofs_and_imports/README.md#single-field-inverse)
