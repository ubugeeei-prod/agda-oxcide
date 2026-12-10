# 0222 Share types across mixed-visibility binders

An explicit typed group can contain hidden and instance binders. Read the
annotation once and preserve the written order and visibility. Adjacent
groups keep the same syntax node for the shared annotation. Check that
node in the context before the group's first binder and reuse its value
across the rest of the group, including when the first binder shadows a
name in the annotation. Read the semantic value back at the appropriate
depth when emitting the next dependent function type.

`Data.List.Properties` uses mixed binders in `++-ʳ++`. Tests cover explicit,
hidden and instance binders, dependent functions, a typed lambda and a
module parameter group. Agda 2.8.0 and `agx check` accept the colocated
example and reject a reference to a name introduced by the same group.

[Corpus and timing results](../bench/history/2026_12_11_mixed_telescope_groups/README.md)
