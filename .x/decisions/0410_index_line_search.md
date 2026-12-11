# Index line search

`Index.position` finds the line of a byte offset with an upper-bound
binary search over `starts`, using the midpoint `low + (high - low) / 2`,
and takes `line = low - 1`; `resolve_offset` runs the same loop over the
checkpoint columns. The result indexes `ends`, `checkpoints`, and
`starts`, so it must be a valid line, and it must be the line holding the
offset.

[`index.agda`](../../lib/text_index/index.agda) models the loop over any
predicate that holds on a prefix of the indices, with `/` taken from
Agda's builtin `div-helper`. It proves:

- `middle-inside`: the native midpoint lies in `[low, high)` for every
  non-empty range.
- `search-end`: with `high - low` probes of fuel the loop stops at the
  end of the prefix: the predicate holds before the result and fails from
  it to the end.
- `search-bounded`: the result never exceeds `high`.
- `position-line`: for nondecreasing line starts with the first at zero
  and at least one line, the loop returns one more than a valid line that
  starts at or before the offset, and the next line, if any, starts after
  it.

That OCaml's `-` and `/` agree with the natural-number operations follows
from `0 <= low < high`, which the model assumes rather than proves about
machine integers. The arrays, the checkpoint walk, and the column search
instance are not modelled separately. This is a specification proof about
the model, not a refinement proof of `index.ml`; record 0386 proves the
same search shape for `Tree.Query.at_byte` in its own model.

The executable conformance test "should find the last line starting at
or before every offset" compares the line `Index.position` reports with a
linear scan of the line starts for every offset of every source of up to
five LF, CR, CRLF, and other pieces.
