# 0252 Retry postponed equations before generalizing

During signature checking, an index equation can initially mention a
metavariable whose scope includes later arguments. A subsequent argument
may find a solution in the outer scope. Retrying the index equation at
that point keeps it from introducing an extra hidden argument.

Settle obligations and retry postponed equations before selecting and
freezing generalizable variables. Reuse declaration settlement when
there are suspended constructors or equations. Unresolved equations
still go through the enclosing declaration's normal checks.

The colocated witness passes its five hidden arguments positionally
and uses both indexed values in a later equation. It checks in Agda
2.8.0 and agx. The previous build expected an extra generalization
argument and misread the witness proof as an indexed value.

[Corpus and timing results](../bench/history/2026_12_11_retry_generalization/README.md)
