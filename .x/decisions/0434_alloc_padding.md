# Arena padding aligns with the least waste

`Alloc.alloc` pads the cursor by `-used land (alignment - 1)` for a
power-of-two alignment. [`alloc.agda`](../../lib/alloc/alloc.agda)
treated the padding as an arbitrary number and noted that it did not
cover the formula.

Its new module `Padding` takes the alignment as `suc a`, so the
alignment is positive. It models the padding in remainder form,
`(A - used mod A) mod A`, with `mod` as Agda's builtin `mod-helper`, and
proves:

- `padding-below`: the padding is below the alignment.
- `aligned`: `used + padding` is a multiple of the alignment.
- `least`: no smaller padding gives an aligned offset.

The proofs rest on remainder lemmas (`mod-small`, `mod-turn`,
`mod-turns`, `split-of`) that the file now proves. The model first
assumed that for a power-of-two alignment and `used ≥ 0`, the bitwise
formula equals the remainder form.

Module `PaddingBits` now proves that identity on a word model. A
(k + m)-bit word is its bits, least significant first, with `land`
bitwise and negation as two's complement: complement and add one,
dropping the carry out of the top bit. For `suc a = 2^k`, `padding-bits`
shows that `-w land (2^k - 1)` has the value `Padding.padding a` gives
the unsigned value of w. The proof uses four facts:

- `mask-low`: masking keeps the k low bits.
- `low-neg`: negating the low bits ignores the rest.
- `value-split`: a word is its high part times 2^k plus its low part.
- `negated`: k-bit negation gives 0 or `2^k - x`.

For `used ≥ 0` the unsigned value is `used`. The model still assumes
that OCaml's unary minus and `land` are these bit operations on an
`int`. It also assumes that `used + padding` does not overflow, because
`used` stays within the slab. Capacity checking is covered by
the earlier sections. This is a specification proof about the model. It
is not a refinement proof of `alloc.ml`.

The executable conformance test "should pad by the remainder that the
padding model assumes" checks the bitwise identity for every
alignment from 1 to 2^20. It uses each `used` from 0 to 4096 and values
near `Sys.max_string_length`. The existing exhaustive alignment test
already checks that each allocation starts at the smallest aligned
offset.
