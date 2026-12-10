# 0282 Wait for erased instance indices

An inner application can request an erased instance whose index is only
known after checking a later operand of an enclosing application. When
search is blocked on local candidates, retain the goal and its lexical
scope. Check the evidence after the declaration has settled its ordinary
constraints. Retaining the scope keeps `where` instances available at the
delayed lookup. Reject missing evidence before accepting a module.

Use evidence that is already convertible without waiting for unrelated
local candidates. Only erased goals can use the erased term while waiting.
Relevant arguments and generalizable signatures retain their existing
search rules. Every deferred search remains subject to the work budget.

[Corpus and timing results](../bench/history/2026_12_11_erased_instance_indices/README.md)
