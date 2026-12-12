# Collect size constraints in linear time

The solver used to append each simplified result to the end of the collected
constraints. With a long list of surviving comparisons, this copied the entire
prefix on every step before building the graph.

Collect surviving comparisons in reverse order and reverse the result once.
This preserves each comparison's position, the first inconsistency, and the
order in which the graph receives its edges. An inconsistent comparison now
returns immediately. The graph's work budget and diagnostics are unchanged.

The [solver comparison](../bench/history/2026_12_12_linear_size_constraints/README.md)
records CPU time and heap allocation at four input sizes. The colocated test
covers a list that mixes surviving and trivial comparisons, with and without
a trailing inconsistency.

The safe specification proves `collect-equivalent` for any sequence of
simplification results. Its invariant relates a forward prefix to the
reverse accumulator after each batch. The theorem establishes agreement of
the two collection models, including rejection, without assuming anything
about the size comparisons themselves.
