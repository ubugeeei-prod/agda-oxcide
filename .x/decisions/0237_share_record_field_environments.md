# 0237 Share record field environments

Construct the environment of each projection by prepending the preceding
field's projected value. The environment already ends with the record
parameters, so no prefix needs to be copied.

A field sort with a closed numeric level or an omega sort is already valid
in the parameter context. For other sorts, check that the quoted term
mentions none of the earlier fields in one allocation-free traversal. Once
that check succeeds, evaluate in the retained context. The earlier field
slots cannot be read, so there is no need to fill a new prefix with
placeholders. This keeps the same universe check for dependent field types.

The term tests exercise the free-variable boundaries under a binder. The
wide record workload checks both ends of the projection environment and
compares HIR at 128 fields.

[Corpus and timing results](../bench/history/2026_12_11_shared_record_environments/README.md)
