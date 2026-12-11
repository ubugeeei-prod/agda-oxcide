# Diagnostic hex bytes

`Diag.json_text` writes diagnostic text that is not valid UTF-8 as
`{"encoding":"bytes","hex":…}`. Byte `i` becomes the digits at `2i` and
`2i + 1`, chosen by `byte lsr 4` and `byte land 15`. Machine consumers
must recover the exact bytes, so the encoding has to be lossless.

[`diag.agda`](../../lib/diag/diag.agda) models the digits as numbers and
takes the quotient and remainder by 16 from Agda's builtin `div-helper`
and `mod-helper`, which equal `lsr 4` and `land 15` on non-negative
integers. It proves:

- `div-mod` and `mod-below`: the builtins account for every unit and
  leave a remainder below the divisor. These are general facts about
  Agda's division, reusable wherever OCaml `/` and `mod` on non-negative
  integers are modelled.
- `split`, `low-digit`, and `high-digit`: every byte is
  `low + high * 16`, and both digits of a byte below 256 are below 16.
- `decode-encode` and `encode-injective`: reading the digits back returns
  the bytes, so different byte strings get different hex text.
- `encode-digits`: every digit written fits one hex character.

The lowercase digit characters, the JSON string around them, and the size
limits are not modelled. That OCaml's `lsr` and `land` agree with the
builtins on bytes is an assumption that the conformance test exercises.
This is a specification proof about the model, not a refinement proof of
`diag.ml`.

The executable conformance test "should write every byte as the two hex
digits it decodes from" renders all 256 bytes and reads the hex text back
as `16 * high + low`.
