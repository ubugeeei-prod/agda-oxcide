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

## Kernel integration

Promote on input or arithmetic overflow and narrow after each wide operation.
This gives every natural one representation. The evaluator, constructor
matching, conversion, index splitting and termination all use the same
predecessor operation. Only conversion to Word64 reduces modulo 2⁶⁴.
Division helpers compare the remaining dividend with the predecessor of
the divisor before forming a successor, including at the 128-bit limit.
Out-of-range results remain resource failures. Literal pattern expansion
still stops at 256 and native scalar lowering still requires machine values.

[Timed control](../bench/history/2026_12_12_wide_naturals/README.md)

The first combined check flagged three outdated resource expectations.
Agda and agx both check the Word64 feature, including wrap and borrow.
Keep the three newly accepted agda2hs modules and the two next diagnostics
as CLI controls. A separate file containing 2¹²⁸ passes upstream Agda and
must stop agx with exit 3. This keeps the resource diagnostic under test
independently of the two libraries' changing import graphs.
