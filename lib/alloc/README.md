# Byte alloc

The arena owns a fixed byte slab. Allocation rounds the cursor up to a power-of-two
alignment, checks capacity using subtraction, and publishes an **unboxed** OxCaml
record handle. The allocation fast path creates no heap object; `zero_alloc` checks
this at native compile time. Handles contain an owner, generation, offset, and
length. Reset advances the generation without clearing bytes; newly allocated
storage must be initialized before its contents are treated as meaningful.

Every access validates ownership, generation, and range. `copy` returns independent
immutable storage. The arena is single-owner and is not a concurrent alloc.
It does not store OCaml objects or promise actual machine-address alignment for
FFI/SIMD: alignment refers to byte offsets within the slab.

`alloc.agda` proves that the subtraction-only capacity check admits exactly the
requests that fit, that the cursor never passes capacity, that a new handle is
valid and disjoint from every handle still valid, and that a handle from before
a reset is never valid again, whatever is allocated later. It does not yet
derive the bitwise alignment formula,
prove absence of machine-integer overflow, or refine the native implementation.
Tests enumerate capacities, offsets, sizes, and alignments against an independent
division-based reference and cover reset, ownership, failed-allocation atomicity,
and invalid accesses.
