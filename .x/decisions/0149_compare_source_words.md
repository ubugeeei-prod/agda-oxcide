# Compare borrowed source ranges by word

`Source.equal_slice` is used by interning, lossless tree equality, lexing, and
no-op replacements. Validate both half-open ranges once, then compare blocks
of eight bytes. A word load is used only where eight bytes fit. Both operands
use the same native byte order. Check any remaining bytes individually.

Publish local input modes and a strict zero-heap-allocation contract. The
pinned OxCaml compiles each pair of word loads and equality to native loads
and a register comparison on arm64. The compare function returns its immediate
result directly. It uses the compiler's built-in load primitive.

The Agda sequence model proves that a matching prefix and a matching suffix
give a matching whole. The native cases exercise a differing byte in every
lane, every alignment, all tail lengths, and the range validity checks.
See the [paired samples](../bench/history/2026_12_10_source_words/README.md).
