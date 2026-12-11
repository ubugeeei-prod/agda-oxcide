# Canonical UTF-8 decoding

`Utf8.decode_at` accepts a sequence only after range checks on its lead
and second bytes: `0xc2` to `0xdf` for two bytes, the `0xe0` and `0xed`
second-byte limits for three, and `0xf0` to `0xf4` with the `0xf0` and
`0xf4` limits for four. These checks are what make decoding canonical:
without them an overlong form or an encoded surrogate would decode to a
scalar that also has another encoding or is not a scalar at all.

The existing model in [`utf8.agda`](../../lib/text_utf8/utf8.agda) keeps
only byte classes. A new section keeps payloads, states the range checks
on payloads as `Accepted`, and proves:

- `canonical`: two accepted sequences with the same decoded base-64
  digits are the same sequence, because each width covers digit patterns
  the others exclude.
- `value-injective` and `decode-injective`: the decoded scalar value
  determines those digits, so equal scalars come from equal sequences.
- `no-surrogate`: no accepted sequence decodes to U+D800 to U+DFFF.

The translation from byte ranges to payload ranges, the masks and shifts,
and machine integers are not modelled. The executable conformance test
"should accept only the canonical encoding of each scalar" decodes every
pair of first and second bytes with boundary continuation bytes and
checks that each accepted sequence is no surrogate and re-encodes to its
own bytes. The existing tests compare every scalar with the standard
encoder and 20,000 sequences with the standard decoder.
