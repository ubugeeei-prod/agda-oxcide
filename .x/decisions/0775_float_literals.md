# Check floating-point literals against the active FLOAT binding

The pinned Agda lexer accepts a decimal fraction, a signed exponent, or
both. Require at least one digit on each side of the point and after an
exponent sign. Recognize complete exponent words before ordinary names.
Keep the dot and its two neighbors in the lossless tree and combine them
only when adjacent. Natural digit separators and radix prefixes belong
to integer notation. Preserve malformed exponent words as names.

[Control measurement](../bench/history/2026_12_12_float_literals/README.md)
