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

The owned instrumenter built the release-profile implementation and ran
`@lib/size_solver/runtest`, with zero skipped points at both revisions.
Lines reached went from 360/379 (95.0%) at `ee216cb8` to 346/357 (96.9%) at
`d1dcc1b6`. Decision outcomes reached went from 209/237 (88.2%) to 202/216
(93.5%). The denominator fell when the dead label branches were removed.
[Before](../bench/history/2026_12_12_linear_size_constraints/coverage_before.json) ·
[After](../bench/history/2026_12_12_linear_size_constraints/coverage_after.json)
