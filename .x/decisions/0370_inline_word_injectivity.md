# Inline word injectivity

`Inline.equal` compares two inline values by their packed integers. That
is sound only if the packed word determines the byte sequence. `pack`
writes byte i at bit `3 + 8i` and the length in the low three bits.

The colocated specification in
[`inline.agda`](../../lib/text_inline/inline.agda) states the word as
`length + payload * 8` with `payload = Σ byte_i * 256^i` over unbounded
naturals, and proves:

- `digits`: base-k decomposition with a digit below k is unique. This is
  the property `land 7`, `lsr 3`, and `land 255` rely on.
- `payload-ignores-padding`: the payload alone does not identify the
  bytes, since a trailing zero byte adds nothing.
- `payload-injective` and `word-injective`: byte lists below 256 with
  lengths below 8 and equal words are equal.
- `word-length` and `byte-digit`: the low digits recover the length and
  the first byte.

This is a specification proof about an arithmetic model. It does not
model 63-bit native integers or show that each `lor` joins disjoint bit
ranges; that step is argued in the comment beside the model. The
executable conformance test "should compare packed words exactly when
the bytes are equal" checks that `Inline.equal` agrees with
`String.equal` for every string up to four bytes over `\000`, `\001`,
and `\255`, plus all-zero and all-`\255` strings of maximum inline
length. The existing native tests decode every byte in every inline
position.

The representation choice between inline and spilled storage is a
separate invariant: `equal` returns false for an inline value and a
spill, which is complete only because every constructor chooses by
length.
