# 0279 Check erased instances after application results

The expected type of a partial application can determine the index of an
omitted instance argument. When checking an application against a known
result type, record the erased instance goal, insert its erased argument,
and compare the result before searching for the evidence. After conversion
each recorded goal still has to resolve. The erased argument carries its
evidence metavariable, which conversion may solve from a checked witness;
the search then compares its result with that solution, as Agda does
(see [0483](0483_instance_search.md#irrelevant-goals-that-conversion-solved)).

Use an unboxed product to return the accumulated goals with the term and
type. Inference without an expected result continues to settle its hidden
arguments during insertion. The colocated example applies a lemma under a
rewrite. An executable rejection case requires evidence even after the
expected result has determined the index.

[Corpus and timing results](../bench/history/2026_12_11_erased_instance_results/README.md)
