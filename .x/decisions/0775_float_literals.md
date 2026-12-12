# Check floating-point literals against the active FLOAT binding

The pinned Agda lexer accepts a decimal fraction, a signed exponent, or
both. Require at least one digit on each side of the point and after an
exponent sign. Recognize complete exponent words before ordinary names.
Keep the dot and its two neighbors in the lossless tree and combine them
only when adjacent. Natural digit separators and radix prefixes belong
to integer notation. Preserve malformed exponent words as names.

[Control measurement](../bench/history/2026_12_12_float_literals/README.md)

## Computation

Use boxed binary64 values in ordinary literal variants so checked imports
can still use Marshal. The pinned compiler checked the strict zero-allocation
contract on the denotational comparator. The implementation follows
Agda 2.8.0's Agda.Utils.Float and Agda.TypeChecking.Primitive modules.
All NaNs have the same denotation. Other literals compare by their unsigned
bits, distinguishing signed zeros. The primitive comparison operations
use numerical equality and order instead. The word conversion returns
nothing on NaN. Quote and unquote carry the same literal.

Bound input conversion to 4,096 bytes and charge its length. Arithmetic,
square root, comparisons, predicates, conversion from Nat and Int, rounding,
word bits, integer ratios and mantissa/exponent conversion compute for closed
arguments. Ties round to even. Floating-point arguments that depend on
metavariables wait for the actual blocker. Constructor identities come
from the checked builtin bindings. Values too large for the existing
128-bit natural representation still raise resource exhaustion.

The pinned decoder removes factors of two until the mantissa is odd.
At signed zero this has no stopping point. Report exhausted steps rather
than enter that loop. Conversion from a ratio, display and transcendental
functions still stay neutral. The concrete equations in library.agda test
agreement at chosen inputs. They do not prove refinement of host arithmetic.
