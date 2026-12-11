# Check upstream Prop and indexed transport cases

The upstream inventory now requires ten additional successful checks and
nineteen additional rejections. They exercise proof irrelevance in
conversion, proof-valued indices and projections, elimination into
`Prop`, and the interaction of `Prop` and `Propω` with universe
levels. Each new rejection was compared against the pinned Agda 2.8.0
error and the corresponding compact agx diagnostic.

`Issue6060.agda` and `Issue7535.agda` previously checked successfully in agx.
Agda reports `CannotGenerateTransportClause`. Its coverage checker generates
indexed clauses after computing a left inverse of the index unification,
and its transport of the arguments after the split fails on a domain in
`Prop` or `Propω`. This failure also applies to a constant family of
types. Putting the proof before the split can change whether the inverse
is available, and ordinary non-cubical matching has no transport clause.

Check this failure for the direct substitution case: a split on a datatype
in `Set` with one bare variable index, a matching nullary constructor
that eliminates that variable, and `Set` domains between that variable
and the split. Inspect both the argument slots already introduced and the
remaining function telescope. Check the index equation only when the
suffix contains a proof domain. The checker test uses a named indexed
datatype as well as the upstream fixtures' equality type. Agda 2.8.0
rejects the trailing proof with each of `--cubical`, `--erased-cubical`,
and `--cubical-compatible`. The before-split proof and an unindexed
split still check.

The check covers the direct substitution case of transport admissibility.
General left-inverse construction, transport after matching constructors
with fields, and cubical composition into a proposition remain open.
