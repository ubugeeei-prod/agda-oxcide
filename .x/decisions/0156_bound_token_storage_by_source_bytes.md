# Bound token storage by source bytes

Every concrete token consumes at least one byte and EOF is virtual. Use
the source length as a ceiling alongside the configured token budget and
the backing buffer limit. Allocate the first block at that bound or 64
entries, whichever is smaller. Subsequent growth doubles up to the same
ceiling. This removes oversized initial blocks for short sources and makes
the last growth respect dense input with roughly one token per byte.

The safe sequence model proves the token count bound and the combination
of two upper bounds by their minimum. Native cases cover exact and rejected
budgets at growth boundaries, virtual EOF, and allocation for a one-byte
input. [Paired samples](../bench/history/2026_12_10_lexer_capacity/README.md)
record the allocation and timing effects.
