# Parallel map

Apply a function to every item of a list on several domains and return the
results in the order of the items.

The function must be portable. That is a mode the compiler checks: a portable
function shares no mutable state with its caller, so its applications cannot
race. Items and results must be immutable data, which crosses domains without
being copied. Nothing in this library is trusted to be free of races; the
checks are in the types of `map`.

Workers claim batches from an atomic counter and read their items from an
immutable array. Each item has one result slot with a single writer. Workers
publish outcomes to their slots and signal completion. The caller also
processes batches, then reads the slots in input order after completion.
Every item runs even if the function raises. The first failure in input order
is raised as `Worker_failed`. The serial path has the same behavior.

Workers come from the compiler's bundled `threads.posix` library. Their
number is bounded by the input length and `max_workers`. Batch size ranges
from one to sixteen items. The input length also bounds the arrays and the
claim counter, including the final claim each worker makes before stopping.

The [Agda model](parallel.agda) proves range witnesses for claims, unique
counter values, disjoint batch intervals, and ordered result assembly.
It assumes the atomic counter and publication operations implement their
runtime contracts. Native tests check order, exactly-once processing,
multi-domain execution, and failure behavior.
