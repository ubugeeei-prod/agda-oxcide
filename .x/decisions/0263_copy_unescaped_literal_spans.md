# 0263 Copy unescaped literal spans

After decoding each escape, use the existing scan to find the next escape
and validate the intervening UTF-8. Copy that span as bytes. A validated
unescaped scalar has the same UTF-8 encoding before and after decoding, so
the span does not need to pass through the scalar encoder.

The decoder continues to bound output by the length of its source span.
Malformed UTF-8 after an escape remains an error. Tests cover multiple
escaped spans, an escape that produces no character, and malformed suffixes.

[Timing samples and corpus results](../bench/history/2026_12_11_copy_literal_spans/README.md)
