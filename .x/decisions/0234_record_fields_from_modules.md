# 0234 Fill record fields from module assignments

A record expression can take an applied module in place of field
assignments. Use the module's exported names after its import directive.
An explicit assignment takes precedence. For an omitted field, require a
unique supplying module or keep the usual inference behavior if none
supplies it. Resolve the module scopes without opening them around the
written field expressions.

Check the fields in declaration order so later field types see the
previous values. The module application checks its arguments through a
portable local callback and returns a scope of applied definitions.

Executable cases cover module arguments, directives, overrides, ambiguity,
type mismatches, and scope. Agda 2.8.0 and `agx check` both accept the
colocated record using an applied module and an override.

[Corpus and timing results](../bench/history/2026_12_11_record_module_fields/README.md)
