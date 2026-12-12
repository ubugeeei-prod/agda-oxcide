# Store erasure on data and record signatures

Accept a quantity only on the declaration carrying the type. A separate
body reopens the header in the same mode. Declare mutual headers in
that mode as well, so constructors, projections and record expressions
obey the rules for definitions inside an erased module (decision 0724).

Agda 2.8.0 and agx agree on 14 probes covering headers, separate
bodies, mutual declarations, record expressions and projections,
constructor matches and run-time references. Chapter 35's negative
example now fails at the run-time constructor use with DefinitionIsErased.
The combined positive example also needs interleaved mutual blocks.
[Measurements](../bench/history/2026_12_12_rewrite_proofs_and_imports/README.md#erased-type-signatures)
