# Hash word stream injectivity

`Hash.slice` mixes the slice length, then one little-endian 56-bit word
for each seven bytes while at least eight remain, then one word for the
remaining one to seven bytes. Because the tail is zero-extended, a tail
alone cannot distinguish trailing zero bytes; the length mixed first is
what keeps such slices apart before the mixer runs.

The colocated specification in [`hash.agda`](../../lib/hash/hash.agda)
models that word stream over unbounded naturals and proves:

- `chunks-lossless`: concatenating the chunks returns the slice.
- `chunks-shape`: chunk lengths depend only on the slice length.
- `chunks-bounded`: each chunk holds one to seven bytes.
- `inputs-injective`: equal mixer inputs (length and words) come from
  equal byte slices.

This is a specification proof about a model of the chunking and packing.
It does not model the rotate-xor-multiply mixer, which is not injective
on 63-bit integers, the eight-byte loads, or the big-endian shift. Native
tests in `hash_test.ml` remain the executable evidence for those. No new
conformance test was added because `Hash` does not expose its word
stream.
