# Static map bucket mixing keeps every fingerprint bit

`Static_map.bucket_index` folds the high half of a fingerprint into the
low half with `fingerprint lxor (fingerprint lsr (Sys.int_size / 2))`
before masking. If this step merged distinct fingerprints, keys could
share a bucket for a reason other than the mask, and the builder would
need more displacement attempts than the hash quality explains.

[`static_map.agda`](../../lib/static_map/static_map.agda) extends the
word model of [0405](0405_machine_word_bounds.md) with a bitwise `lxor`
and proves:

- `lsr-lxor`, `lsr-lsr`, `lsr-past`: `lsr` distributes over `lxor`,
  shifts compose by addition, and shifting by at least the width clears
  the word.
- `unmix-mix`: for an n-bit word and a shift h with n ≤ 3h,
  `y lxor (y lsr h) lxor (y lsr 2h)` recovers the word from its mix.
- `mix-injective`: equal mixed words come from equal fingerprints.

On 63-bit OCaml ints h = 31 and 63 ≤ 93. The model does not cover the
hash function, the choice of mask bits, or the bucket distribution, and
it assumes that OCaml's `lxor` and `lsr` are these bit operations. This
is a specification proof about the model, not a refinement proof of
`static_map.ml`.

The executable conformance test "should mix bucket fingerprints without
losing bits" restates the mixing expression of `bucket_index` and checks
the modelled inverse on edge words, including `min_int`, `max_int`, `-1`,
and every single-bit and sign-filled word. It does not call
`bucket_index`, which is internal to the module.
