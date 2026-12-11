# 0302 Store known size-change cells

Wide recursive functions can have thousands of forwarded section
parameters. A bare variable relates only to a bare parameter with the
same head. Index those parameters by level and keep the complete
comparison for other patterns. Resolve large parameter lists when a
recursive call is found, using a local array to look up the values. The
small-context path keeps direct list lookup. The parameter list grows
by prepending and is collected in its original order.

Keep small size-change matrices dense. Store larger matrices as row
offsets and sorted, packed pairs of column and order. Composition visits
only the known edges when either input is sparse. The accumulator keeps
the best order for each column and emits each column once. The row
emitter is borrowed for the duration of construction.

Composition tests compare dense and sparse input combinations with the
cell definition. A source test verifies both descent and rejection in a
144-parameter section.

[Corpus and timing results](../bench/history/2026_12_11_sparse_size_change/README.md)
