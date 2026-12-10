# 0261 Classify and display Unicode characters

Use a pinned Unicode 15.1 table for character classification and simple case
mappings. Character reduction reads owned immutable tables with checked
strict zero-allocation lookups. The packed representation shares pages and
case deltas, and the generator checks every code point against the reference
when it is available. String gaps use the same whitespace property as
`primIsSpace`.

Keep `Char` values as Unicode code points. Render `primShowChar` with the
same delimiters and escapes as Agda 2.8.0. Printable Unicode is encoded once
into the output buffer. The colocated Agda proofs exercise the predicates,
case mappings, and display with Unicode, control characters, and quotes.

[Unicode data and oracle format](../../lib/text/unicode/README.md)

[Corpus and timing results](../bench/history/2026_12_11_unicode_characters/README.md)
