# Store only present size edges

The size graph uses a table where a missing key already represents the
absence of an edge. The extra `Unconnected` label was never stored:
`insert` skipped it, and graph closure only composed successful lookups. It
still made every edge operation handle an impossible label.

Use the lookup's option at the graph boundary and keep comparison and offset
on every stored edge. The hypothesis comparison handles missing edges before
calling the label comparison. `Top` remains a node for size infinity, so
both strict finiteness bounds and non-strict bounds still use real edges.

Tests assert that an unconnected hypothesis produces the expected diagnostic
and that a constant can witness a strict upper bound. When a rigid is also
available, the existing preference for the rigid still applies.
[Paired solver measurements](../bench/history/2026_12_12_linear_size_constraints/README.md#edge-label-refactor)
cover both a repeated edge and closure of a strict chain.
