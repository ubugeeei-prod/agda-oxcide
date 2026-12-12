# Measure JSON output before allocating it

The JSON renderer formerly grew a reusable text buffer and copied the
completed bytes into an owned string. It also built a closure for each
container and each quoted string. Large protocol replies paid for both
the buffer growth and those short-lived allocations.

Use one traversal with two modes. The first pass counts the exact bytes
and validates each string before charging its opening quote. This ordering
matters when both malformed UTF-8 and an exhausted byte budget are present.
An earlier failure, including the node charge for a key, still wins. The
second pass traverses the same immutable tree with a private buffer of the
measured length. Both passes subtract the bytes already used before
checking a slice and charge names separately from values. Sibling lists
use tail recursion and only nesting consumes depth. No reference to the
buffer survives the conversion to the published string.

The parser's existing word scanner recognizes complete spans of unescaped
ASCII. After an escape or a validated multibyte scalar, resume the same
scanner at the next ordinary ASCII byte. The 32 control escapes are fixed
at module startup. Remove the now unused text builder dependency and
retain its previous exception for impossible output capacities.

[Paired measurements](../bench/history/2026_12_12_json_render/README.md)
include the slower intermediate trials, output equality and budget
checks. Native tests bound allocation on 8,192 nested objects and check
UTF-8 error order at exhausted limits. The measurements cover rendering
in isolation. The effect on complete editor requests remains open.
