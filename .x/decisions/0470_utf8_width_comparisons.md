# UTF-8 width comparisons are the digit tests

[Decision 0450](0450_utf8_encoding_payloads.md) modelled `encode_into` on
a scalar's base-64 digits and took as given that its width comparisons,
`scalar < 0x80`, `< 0x800`, and `< 0x10000`, are digit tests. It left the
derivation open because the unary order makes numbers up to 0x10000
expensive to check.

The section "The width comparisons are the digit tests" of
[`utf8.agda`](../../lib/text_utf8/utf8.agda) derives them. It compares
with Agda's builtin `<` on `value`, the scalar that the digits denote, and
reasons symbolically, so no number up to 0x10000 is evaluated. With the
three low digits below 64 it proves:

- `below-0x80`: `value < 128` is d₃ = 0, d₂ = 0, and d₁ < 2.
- `below-0x800`: `value < 2048` is d₃ = 0, d₂ = 0, and d₁ < 32.
- `below-0x10000`: `value < 65536` is d₃ = 0 and d₂ < 16.
- `comparison-width`: for every Unicode scalar, the width chosen by the
  three comparisons, as `encode_into` chooses it, is the width of the
  sequence that `encoded` gives.

The builtin `<` agrees with OCaml's `<` on these non-negative values.
The model still leaves out byte values, `lor` as the addition of a class
base, and the output range checks. This is a specification proof about
the model, not a refinement proof of `utf8.ml`. The conformance test
"should ensure that every Unicode scalar agrees with the standard encoder"
covers the implementation for all 1,112,064 scalars.
