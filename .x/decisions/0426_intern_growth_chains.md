# Intern growth never lengthens a collision chain

`Intern.grow` doubles the bucket array and moves every symbol, chain by
chain, to the front of the chain at `hash land (2s - 1)`. `intern`
refuses to extend a chain that already holds `max_bucket_length`
symbols. That bound limits the work of every lookup only if growth
cannot lengthen a chain past it, which the comment in `intern.ml`
asserts and no proof covered.

[`intern.agda`](../../lib/text_intern/intern.agda), module `Growth`,
represents a symbol by its hash, the old array by its chains in index
order, and the new array as a function from index to chain. It moves
the chains in the same order as `grow`. It takes the old and new bucket
functions and a map `down` with `old h ≡ down (new h)` as parameters,
and it proves:

- `grow-shorter`: if every old chain holds only symbols of its own
  bucket, each new chain is no longer than the old chain at `down j`.
- `grow-bounded`: so growth keeps every chain within a limit that held
  before.
- `grow-findable`: every moved symbol is in the new chain its new index
  selects.

For power-of-two sizes, `down j = j land (s - 1)`. The model assumes
`(h land (2s - 1)) land (s - 1) = h land (s - 1)` rather than proving it.
The executable conformance test "should keep each hash's old bucket when
the table doubles" checks that identity on edge words at every width
whose doubled size is a positive `int`. The model leaves out array sizes,
the growth trigger, hashing, and allocation failure during growth. This
is a specification proof about the model. It is not a refinement proof
of `intern.ml`.
