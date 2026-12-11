# Incremental stamps stay faithful across revisions

[`incremental.agda`](../../lib/incremental/incremental.agda) proved that
one publish keeps a dependency edge faithful. On a faithful edge, an
unchanged stamp means an unchanged value. Its note said the model did
not extend this across many revisions. Between two reads by a
dependent, a dependency may be recomputed, or an input set, any number
of times.

The new section models those runs as a history from the cell the
dependent saw to the cell now. Each step is a `publish` at a revision
later than the cell's last change. `set` compares and stamps in the
same way. The section proves:

- `publish-since`, `history-since`: through a history, the cell stays
  either the one seen or carries a stamp later than the one seen.
- `history-faithful`: every history keeps the edge faithful.
- `reuse-after-histories`: a dependent whose stamps are all unchanged
  after any histories of its dependencies may reuse its cached result.
  This follows from the existing `reuse-correct`.

The section takes the revision order as an input, the hypothesis
`changed c < r`. It does not derive that hypothesis from the engine's
counter. It covers the edges of one dependent, not the recursive
refresh of a whole graph, dynamic dependency sets, or cycles. This is a
specification proof about the model. It is not a refinement proof of
`incremental.ml`.

The executable conformance test "should rerun a dependent whose input
changed and changed back" sets an input through several unread
revisions back to the value the dependent saw. It checks that the moved
stamp makes the dependent run again with the correct result. The
existing randomized test, which compares against 1,001 fresh
evaluations, covers whole graphs.
