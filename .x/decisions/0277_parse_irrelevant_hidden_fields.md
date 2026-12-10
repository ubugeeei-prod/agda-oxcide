# 0277 Parse irrelevant hidden fields

Accept a leading irrelevance marker on an implicit or instance field,
including `.{field}` and `.{{field}}`. Use the ordinary field declaration
path for its binder visibility and pass irrelevance to the existing
record elaborator.

The source examples check an ordinary projection of a record with both
kinds of field. They also prove equality of two records that differ in
both irrelevant fields.

[Agda 2.8.0 irrelevance](https://agda.readthedocs.io/en/v2.8.0/language/irrelevance.html)
and [corpus and timing results](../bench/history/2026_12_11_irrelevant_hidden_fields/README.md)
