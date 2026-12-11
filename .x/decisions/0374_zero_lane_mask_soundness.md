# Zero-lane mask soundness

`Scan.swar` skips eight-byte words for which `contains_byte` reports no
candidate. The specification already proved that skipping blocks with
any test that has no false negatives returns the scalar result. It left
open whether the zero-lane mask
`(d - 0x0101…01) land (lnot d) land 0x8080…80`, with
`d = word lxor repeated`, is such a test.

[`scan.agda`](../../lib/text_scan/scan.agda) now models a word as its
byte lanes from the least significant one, the subtraction as lane-wise
subtraction of one with a borrow carried upward, and a marker as the
high bit of the subtracted lane and of the complemented difference. For
any lane difference `δ` with `δ n n ≡ 0`, it proves:

- `zero-lane-marked`: no borrow reaches the lowest zero lane, so its
  marker is set.
- `word-test-sound`: the word test never clears a block that contains
  the needle.
- `word-find`: the word search returns the scalar result for every cut
  into blocks and tail.

A checked example shows a false candidate: a lane holding one above a
zero lane is also marked, which costs only a scalar refinement.

The model does not prove that 64-bit two's-complement subtraction equals
the lane-wise borrow subtraction, that `land 0x80…80` reads each lane's
high bit, or that `lxor` satisfies `δ n n ≡ 0`. Those steps remain
covered by the exhaustive target-byte, lane, and range tests in
`scan_test.ml`, which compare SWAR with the scalar search.
