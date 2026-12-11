# Size-change termination

Decide whether a set of mutually recursive functions terminates by the
size-change principle, as Agda 2.8.0 decides it (`Agda.Termination.Order`,
`CallMatrix`, `CallGraph`, and `Termination`). The library knows nothing
about terms or types: the caller describes each call by a matrix that relates
every argument of the callee to every parameter of the caller as unknown, or
as smaller by a number of constructors, which may be negative and may be
usable as evidence of termination.

Composition follows Agda's semiring with a cutoff, `--termination-depth`
less one: depths outside the cutoff collapse, so composition is not
associative and the closure composes in Agda's order. The closure keeps, for
each pair of functions, only the least informative calls, as Agda's
`Favorites` do, and a call is idempotent when composing it with itself is not
worse. The functions pass when every idempotent call from a function to
itself strictly and usably decreases an argument in its own position.

Matrices are immutable. Small matrices keep two bytes per cell in a string;
larger ones keep only the known cells of each row, packed into integer
arrays. `matrix_rows` takes only the known cells of each row, in column
order. The scalar operations on orders and `get` are checked `[@zero_alloc]`.
The calls kept and the compositions made are bounded; reaching a bound raises
`Resource_exhausted`, distinct from a failed check.

The safe model proves laws of the order algebra (commutativity, the zero,
`le` as identity within the cutoff, iteration of strict and non-strict
loops), counterexamples to associativity and to commutativity of `best` that
explain why the closure keeps Agda's order, and the cell and sparse-entry
encodings. It does not prove the size-change principle itself, nor that this
closure computes the model's.
