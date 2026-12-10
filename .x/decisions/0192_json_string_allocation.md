# 0192: Enforce allocation contracts in JSON string decoding

The [bottleneck survey](../bench/history/2026_12_10_bottleneck_survey/README.md)
found that JSON string decoding was the most frequent CPU leaf for
byte-identical LSP document updates. Decode the bytes before checking
document equality so malformed JSON continues to fail at the same offset.

Use an allocation-free scan for ordinary ASCII spans, checking complete
words and refining at quotes, escapes, controls, and non-ASCII bytes.
`plain_end` uses `[@zero_alloc strict]`. `string_span` and
`scan_escapes` use `[@zero_alloc]` so the compiler checks their successful
paths while errors can still carry a diagnostic. The escaped-string path
sizes the decoded value, allocates the exact byte buffer, then writes into
it from the same immutable input. No growing temporary buffer or final copy
is needed on that path.

An isolated compile with `Bytes.create` added to `plain_end` failed the
strict allocation check and reported the allocation through both callers.

The [allocation and native CLI measurements](../bench/history/2026_12_10_json_string_allocation/README.md)
cover ordinary LSP traffic as well as dense escapes and raw UTF-8.
Apply the same approach to transient allocations in typing after locating
their call sites with allocation profiles. Sharing imports across roots
and reusing declarations across edits also need changes to the scope of
cached results.

[OxCaml zero-allocation checker](https://oxcaml.org/documentation/miscellaneous-extensions/zero_alloc_check/) ·
[Allocation-guided optimization example](https://theconsensus.dev/p/2026/06/27/the-feature-in-oxcaml-more-languages-should-steal.html)
