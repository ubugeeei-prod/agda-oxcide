# 0227 Check erased instance evidence after its index is determined

Checking an application can determine an instance index from later written
operands or the expected result. An irrelevant instance contributes an
erased term, so its evidence can be checked once these other constraints
are available. Carry the request only within the current call. Resolve
every skipped instance before returning the checked term.

Written instance arguments and relevant inferred instances keep their
existing checking order. The colocated Agda example checks an index
supplied by a later tagged argument. Executable cases also cover the
expected-result path and reject both forms when the index lacks evidence.

[Corpus and timing results](../bench/history/2026_12_11_erased_instance_timing/README.md)
