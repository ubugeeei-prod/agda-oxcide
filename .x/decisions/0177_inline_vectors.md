# Store short vectors inline

`Inline_vec` is a fixed-length snapshot for non-float values. Its descriptor
is an unboxed product with two nullable element fields and one nullable
immutable-array pointer. Zero through two elements use only the inline fields.
Longer inputs copy once into an immutable array. The arrays and vector fields
own their sequence of element references.

The exported kind keeps the element's mode bounds. Dedicated inline
constructors, length, and checked indexed access carry strict allocation
contracts. The bounded access to a wide vector uses the same immutable array
for its length check and read. Non-float elements preserve the allocation
contract for wide reads.

Direct snapshots of one or two elements saved 16 or 24 heap bytes per operation
against copied immutable arrays on the measured host. Embedded vectors trade
two additional record words for the eliminated short array. Width two saved
8 bytes when embedded, width one matched the baseline, and empty or wide
vectors cost 16 extra bytes. [Paired observations and reproduction](../bench/history/2026_12_10_inline_vec/README.md)

Keep Tree's array representation. The current `Lex.tree` entry point builds a
flat root and reaches Tree only through a lexer test. The sampled owned and
standard-library fixtures produced 55 to 7,187 children per root. Embedding an
inline descriptor would add words to these roots without improving their array
copy or logarithmic offset lookup.

The colocated safe model covers ordering, length, and valid and invalid lookup
over sequences of captured elements. Native tests cover shallow ownership,
portable access, and per-operation heap allocation.
