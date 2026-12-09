# Parallel map

Apply a function to every item of a list on several domains and return the
results in the order of the items.

The function must be portable. That is a mode the compiler checks: a portable
function shares no mutable state with its caller, so its applications cannot
race. Items and results must be immutable data, which crosses domains without
being copied. Nothing in this library is trusted to be free of races; the
checks are in the types of `map`.

The queue of items and the list of results are immutable lists in atomic
cells, updated by compare-and-set, so no lock is held while an item is
processed. The calling domain takes items too, so progress never depends on a
spawn succeeding. Every item is processed even if the function raises for
some; the first failure in list order is then raised as `Worker_failed`. With
one worker nothing is spawned and the behaviour is the same.

Threads come from the compiler's bundled `threads.posix` library. The number
of workers is at most the number of items and at most `max_workers`.

The safe model proves that results placed by index do not depend on the order
in which they arrive: two arrivals for different items commute anywhere in the
sequence, and arrivals in list order fill the slots with the mapped list. It
does not model the queue, and it does not prove that every item is taken
exactly once; the named cases count the applications.
