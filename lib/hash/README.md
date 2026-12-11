# Hash

Use `Hash.int` to mix one word into a seed. Use `Hash.slice` to hash a borrowed
byte range without copying or allocating. Both operations use native integer
arithmetic. The result can be used in an in-memory table with an exact key
comparison and an explicit work budget.

The byte mixer consumes seven bytes at a time from an eight-byte load and
packs the remaining bytes into a final word. All 56 consumed bits fit in a
native integer. Each update rotates the previous state and multiplies by an
odd constant. The final mix folds upper bits down so short keys with a common
prefix also affect low bucket bits.

[`hash.agda`](hash.agda) models the words passed to the mixer after the seed:
the slice length, then each seven-byte word, then the tail word. It proves
that this word stream determines the bytes (`inputs-injective`), so
collisions on equal seeds come only from the finite-width mixer. The model
uses unbounded naturals and does not cover the mixer arithmetic, the
eight-byte loads, or byte order.
