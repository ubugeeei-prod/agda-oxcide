# Bitset word layout

A `Bitset` above 64 bits stores `((capacity - 1) lsr 6) + 1` native
words in one byte buffer and reads lane `index` with an unchecked
eight-byte load at `(index lsr 6) lsl 3`, under the mask
`1 lsl (index land 63)`. Memory safety depends on every load for an
index below the capacity staying inside the buffer, and the lane-wise
laws of the existing model depend on distinct indices using distinct
lanes.

[`bitset.agda`](../../lib/bitset/bitset.agda) writes an index as
`bit + word * 64` with `bit < 64`, which is what `land 63` and `lsr 6`
compute for a nonnegative index, and proves:

- `word-bounded`: an index at most `capacity - 1` lies in a word at most
  the last word.
- `load-inside`: the eight bytes loaded for that word end inside the
  buffer of `(last-word + 1) * 8` bytes.
- `lanes-unique`: equal indices have equal words and bits, so a write to
  one lane never changes another index.

This is a specification proof about the decomposition over unbounded
naturals. It does not model `lsr`, `land`, `lsl`, or the 64-bit masks.
The existing native tests remain the executable evidence: they create
sets at capacities 0, 1, 63, 64, 65, 127, 128, and 129, and insert and
remove every lane of a 193-bit set while checking every other lane.
