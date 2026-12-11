# JSON string escapes

`Json.render` writes a string through `quoted`: it copies bytes except
`"`, `\`, and the control bytes below 0x20, writes the seven short escapes
JSON has, and writes `\u00XX` with lowercase hex digits for the remaining
control bytes. The language server sends every diagnostic and document
text through this writer, and the parser must read the same bytes back.

[`json.agda`](../../lib/json/json.agda) models the writer as `written`
and the reader of a string body as `body`, which follows `string_span`,
`escaped_scalar`, and `hex_value`: plain bytes are copied, raw control
bytes are rejected, and the closing quote ends the body. It proves:

- `step`: each byte the writer emits reads back as that byte. The short
  escapes are resolved case by case, and every control byte is checked by
  evaluation through its `\u00XX` escape.
- `body-written`: reading the written body returns exactly the original
  bytes and stops right after the closing quote, leaving the rest of the
  input untouched.
- `written-injective`: distinct strings are written as distinct bytes.

OCaml's `lsr 4` and `land 15` on a byte are modelled by Agda's builtin
division and remainder by 16. Bytes at or above 0x80 are plain bytes in
the model; the UTF-8 validity the writer requires and the reader checks
again is not modelled, nor are byte budgets or `\uXXXX` escapes outside
ASCII, which the writer never emits. This is a specification proof about
the model, not a refinement proof of `json.ml`.

The executable conformance test "should write each ASCII byte as the
model escapes it and read it back" renders every pair of ASCII bytes and
every ASCII byte between two-byte UTF-8 characters, compares the output
with the model's escape choice, and parses it back.
