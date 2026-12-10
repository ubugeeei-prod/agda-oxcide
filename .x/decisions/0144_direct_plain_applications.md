# Resolve ordinary applications directly

The allocation profile of full checking includes the precedence parser's
temporary return products even for ordinary applications. Scan for an
all-atom input and build its application directly. Walk its arguments from
right to left with an OxCaml mutable local, storing each leaf in the final
argument list. Keep the precedence parser for sequences with operator parts.

An atom sequence consumes one resolution step, including the empty sequence.
The empty sequence retains its error position and a singleton remains a leaf.
The colocated Agda model proves that building from the right preserves source
order. Native cases check the budget, head, and order on a wide application,
alongside the existing cases for operator precedence and backtracking.

The [paired benchmark](../bench/history/2026_12_10_plain_application/README.md)
retains the whole suite. Allocations fall in full checking and in the typing
stage, with matching results and document work.
