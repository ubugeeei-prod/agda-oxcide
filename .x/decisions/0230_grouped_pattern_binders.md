# 0230 Parse multiple patterns under a shared binder type

One typed binder group can contain several parenthesized patterns or named
pattern aliases, including inside a hidden group. Look ahead only far
enough to identify the binder group, then parse each pattern normally.
Keep the written order, visibility, aliases, and one shared type annotation.

The existing pattern elaborator binds the record fields after the shared
type is established. The parser test checks both aliases share the same
annotation node. Agda 2.8.0 and `agx check` accept the colocated module,
including named application of both hidden aliases.

[Corpus and timing results](../bench/history/2026_12_11_grouped_pattern_binders/README.md)
