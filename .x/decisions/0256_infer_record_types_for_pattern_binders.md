# 0256 Infer record types for pattern binders

When a pattern binder starts with a unique constructor of a record
with eta equality, the constructor determines the shape of its type.
Infer its parameters through the datatype telescope and equate the
result with the binder's expected type. The existing projection
elaborator checks the constructor and its fields.

Infer lambda bodies under the same scoped pattern bindings used for
checking lambdas. An unannotated let-bound lambda can then infer its
domain from the record constructor. The witness in `binders.agda`
checks a concrete call and reduction with Agda 2.8.0 and agx.

[Corpus and timing results](../bench/history/2026_12_11_record_pattern_inference/README.md)
