# Machine word bounds for static map lookups

`Static_map.find_slice` reads `buckets` and `slots` with an unchecked
`get`. The bucket is `mixed land (Iarray.length buckets - 1)` with a
power-of-two length `1 lsl k`, and a displaced slot is
`Hash.int … lsr slot_shift` with `slot_shift = Sys.int_size - slot_bits`
and `1 lsl slot_bits` slots. Both reads are in bounds only if these bit
operations keep the index below the table size for every hash value,
negative ones included.

No earlier model covered machine-integer bit operations.
[`static_map.agda`](../../lib/static_map/static_map.agda) now models an
n-bit word as its bits, least significant first, so a word's sign does
not matter, with `land` bitwise and `lsr` a logical shift. It proves:

- `word-below`: an n-bit word is below 2^n.
- `masked-below`: masking with k low ones gives a value below 2^k.
- `ones-value`: k low ones are 2^k - 1, the mask `length - 1`.
- `shifted-below`: shifting an n-bit word right by n - b gives a value
  below 2^b.

The model is reusable wherever a proof needs `land`, `lsr`, or a word's
range; files are checked with their own directory as the include path,
so another component would copy it. It does not model the hash functions
or `lxor`, and it does not show that OCaml's operators are these bit
operations. This is a specification proof about the model, not a
refinement proof of `static_map.ml`.

The executable conformance test "should keep masked buckets and shifted
slots below their table sizes" checks both bounds for edge words,
including `min_int`, `max_int`, `-1`, and every single-bit and sign-filled
word, at every width whose table size is a positive `int`.
