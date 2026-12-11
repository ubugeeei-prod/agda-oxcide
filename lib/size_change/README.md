# Size-change termination

Decide whether a set of mutually recursive functions terminates by the
size-change principle. The library knows nothing about terms or types: the
caller describes each call by a matrix that relates every argument of the
callee to every parameter of the caller as unrelated, not larger, or strictly
smaller.

The call graph is closed under composition. The functions pass when every
idempotent call from a function to itself strictly decreases an argument in its
own position. Lexicographic and permuted descent need no special case.

Matrices are immutable. Small matrices keep one byte per cell in a string;
larger ones keep only the known cells of each row, packed into integer arrays,
so comparing and hashing either form does not follow pointers. `matrix_rows`
takes only the known cells of each row, in column order. The scalar
operations `compose_order`, `best`, and `get` are checked `[@zero_alloc]`.
The closure can grow exponentially in the arity, so the number of distinct
calls is bounded; reaching the bound raises `Resource_exhausted`, distinct
from a failed check.

The safe model proves the algebra the closure relies on: composition is a
monoid with a zero, the better-of operation is a semilattice, composition
distributes over it, and a decreasing idempotent call stays decreasing when it
is repeated. It does not prove the size-change principle itself, nor that this
closure computes the model's.
