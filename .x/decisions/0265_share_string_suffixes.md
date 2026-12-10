# 0265 Share string suffixes

`primStringUncons` returns the first scalar and the rest of the string in the
verified Maybe and Sigma constructors. Validate the constructor types and
the primitive type before reduction can construct either value.

Carry an immutable string and a byte offset in each checked text literal.
A split advances the offset by one UTF-8 scalar. When at least half the
backing bytes have been consumed, copy the remaining bytes into a new backing
string and reset the offset. A retained tail holds at most twice its own byte
length, and total bytes copied by successive splits are bounded by the
original size. Charge evaluation for any bytes that are copied.

Conversion and primitive equality compare the visible ranges directly with
a checked zero-allocation comparison. Concatenation and display copy only
the visible bytes. Executable cases check the shared and compacted forms,
and the colocated Agda specifications check the offset model and the visible
results of the string primitives.

[Timing and memory results](../bench/history/2026_12_11_string_suffixes/README.md)
