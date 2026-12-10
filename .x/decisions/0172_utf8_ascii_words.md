# Validate ASCII words before decoding UTF-8

`Utf8.valid` serves diagnostics, URI validation, and JSON rendering. It now
recognizes an ASCII prefix eight bytes at a time with the pinned OxCaml
native word load and a mask of each byte's high bit. The mask works in either
byte order. Each load requires eight remaining bytes. The first word with
a high bit set and any tail go through the same scalar decoder as
`Utf8.decode`, with the input length already known. Validation stops at
the first malformed scalar.

The borrowed string and strict zero-allocation contract are visible in the
interface. The colocated Agda model proves that a recognized ASCII prefix
fits in the input and that skipping its bytes preserves the scalar scan
from the same suffix. The native tests compare the actual word and tail code
against the bundled UTF-8 validator on every byte value at each tested word
position, together with valid and malformed multibyte sequences spanning
word and input boundaries.

The [release comparison](../bench/history/2026_12_10_utf8_ascii/README.md)
records ASCII inputs, dense and mixed Unicode, early and late rejection,
and a diagnostic through `Json.render`.
