# Distinguish validated spans when rendering JSON strings

The [exact output traversal](0767_json_render_size.md) scans each key and
string once when sizing and again when writing. Check the two quotes and
payload together when the entire string is ordinary ASCII. The subtraction
uses the remaining byte budget and makes even an empty string cost two
bytes. For other inputs the size pass still validates the entire string
before charging the opening quote. Output storage remains private until
both passes finish.

After validation, each byte of a multibyte scalar can be copied unchanged.
Only ASCII controls, quotes and backslashes need escapes. The output scanner
examines complete eight-byte words, using bits 5, 6 and 7 of each lane to
distinguish controls. It refines candidate words and the tail in byte order.
Keep the parser's existing ASCII scanner independent. It must stop before
a non-ASCII byte for validation. Two trials of a shared scanner suggested
a slowdown on mixed inputs, but two copies of the baseline parser also
showed a difference of similar size.

For copies of one, two, four and eight bytes, use checked, equal-width loads
and stores. Both ends use native byte order and the same width, so even
unaligned multibyte fragments preserve every byte. Other lengths keep the
standard blit. The common traversal still handles both passes. Forcing it
to inline increased the compiled object size and hurt some small inputs.

[Paired measurements](../bench/history/2026_12_12_json_escaping/README.md)
cover diagnostics, completions, hover, source, and Unicode controls. Tests
cross every ASCII value with each byte lane inside validated text, check
unaligned copies and feed every insufficient budget for representative
keys and values. Whole language server latency remains unmeasured.
