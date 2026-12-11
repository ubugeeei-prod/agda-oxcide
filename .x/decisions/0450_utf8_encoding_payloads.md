# UTF-8 encoding produces the one accepted sequence

[`utf8.agda`](../../lib/text_utf8/utf8.agda) proved that the decoder
accepts only canonical sequences (`canonical`, `decode-injective`). It
also proved that encoding inverts decoding on byte classes. Its payload
section did not model `encode_into`. The exhaustive executable test
compares `encode_into` with the standard encoder on every scalar.

The new section models `encode_into` on the scalar's base-64 digits
d₃ d₂ d₁ d₀. Its lead payloads `scalar lsr 6`, `lsr 12`, and `lsr 18`, and
the digits it writes into continuation bytes, are those digits. Its width
tests become digit tests:

- `scalar < 0x80` is d₃ = d₂ = 0 and d₁ < 2.
- `scalar < 0x800` is d₃ = d₂ = 0 and d₁ < 32.
- `scalar < 0x10000` is d₃ = 0 and d₂ < 16.

`Scalar` states that the digits are a Unicode scalar: low digits below
64, at most U+10FFFF, and not a surrogate. The section proves:

- `encode-accepted`: every scalar encodes to a sequence that the
  decoder's range checks (`Accepted`) admit.
- `encode-digits`: decoding that sequence gives back the digits.
- `encode-unique`: with `canonical`, it is the only accepted sequence
  with those digits.

The model takes the digits as input. It does not derive the digit tests
from the scalar comparisons. That would need order proofs on numbers up
to 0x10000, which the unary order makes expensive to check. It also
leaves out byte values, `lor` as the addition of a class base, and the
output range checks. This is a specification proof about the model, not a
refinement proof of `utf8.ml`. The conformance test "should ensure that
every Unicode scalar agrees with the standard encoder" covers the
implementation for all 1,112,064 scalars.
