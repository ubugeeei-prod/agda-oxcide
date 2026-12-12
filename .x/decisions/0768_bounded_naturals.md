# Widen natural arithmetic on demand

The agda2hs Word and Int modules bind 2⁶⁴ as a natural. A 64-bit unsigned
container alone cannot represent that bound. A 128-bit natural also covers
every product of two Word64 values. Keep tagged integers for small values
and isolate wider arithmetic in a language-independent library.

The fallback stores 16 big-endian bytes. Numeric order is byte order and
checked imports can serialize the immutable value. Base 256 keeps a partial
product plus carry and accumulator below 65536. Division consumes 128 bits
from the dividend, maintaining a remainder bounded by the consumed prefix.
Parsing is linear in the digit count with fixed scratch. Overflow is explicit.
Only the low-word operation discards high bits.

The safe Agda model proves the two outcomes of a bound check. Executable
tests cover arithmetic at the word and 128-bit boundaries and compare with
machine arithmetic on small values. Refinement of byte arithmetic remains open.
