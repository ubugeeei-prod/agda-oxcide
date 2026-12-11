# Byte lookup search

`Tree.Query.at_byte` descends one inner node at a time. Each inner node
caches `starts`, the prefix sums of its children's widths, and an
upper-bound binary search counts the starts at or before the relative
position; the child before that count holds the byte. Zero-width
recovery nodes share their start with the next child, and the upper
bound must skip them, or the descent would stop in an empty node.

[`tree.agda`](../../lib/tree/tree.agda) now proves, for any probe choice
strictly inside the search range:

- `search-boundary`: over a predicate that holds on a prefix, the search
  returns the boundary of that prefix, and `high - low` steps of fuel
  suffice because each probe narrows the range.
- `at-byte`: for a position inside a node, the search over its starts
  returns one more than the index of a child that starts at or before the
  position and ends after it, so that child has positive width and the
  `assert false` branch is unreachable.

A checked example runs the native midpoint `low + (high - low) / 2` on
widths 2, 0, 3 and skips the empty child. `halve-picks` proves that the
native midpoint, with `/` modelled by Agda's builtin `div-helper` on
natural numbers, lies inside every non-empty range, so `at-byte-native`
instantiates `at-byte` with it. That OCaml's `high - low` and `/` agree
with the natural-number operations follows from `0 <= low < high`, which
the model assumes rather than proves about machine integers. The model
does not model the arrays or the loop over levels; each level repeats the modelled step on a relative
position. The executable conformance test "should find the token holding
each byte past zero-width children" checks every position of every node
with up to five children of widths 0, 1, and 2.
