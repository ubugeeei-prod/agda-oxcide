# Size-change cell codes compute composition

`Size_change` stores each order as a byte code: 0 for unknown, 1 for not
larger, and 2 for smaller. The dense composition loop works only on
codes. It skips zero codes, takes the larger of two nonzero codes, and
overwrites a cell only with a larger code. Sparse rows pack each entry
as `(column lsl 2) lor code`. The algebra in
[`size_change.agda`](../../lib/size_change/size_change.agda) was stated
on orders, so nothing tied the code loop to it.

The file now proves:

- `code-compose`, `code-best`: on codes, `compose_order` is zero when
  either side is zero and the larger code otherwise, and `best` is the
  larger code.
- `cell-codes`: folding a row of products on codes from zero gives the
  code of the composed cell.
- `column-pack`, `order-pack`: an entry reads back its column with
  division by 4 and its order with the remainder.
- `pack-ordered`: packing keeps columns in order, so the binary search
  in `get` sees a sorted row.

The model assumes that `lsl 2`, `lor`, `lsr 2`, and `land 3` act as
`* 4`, `+`, division by 4, and remainder by 4 on nonnegative columns no
larger than `max_int lsr 2`, which `matrix_rows` checks. It omits the
byte strings, the touched-column list of sparse composition, and the
size limits. This is a specification proof about the model. It is not a
refinement proof of `size_change.ml`.

The executable conformance test "should compute composition on cell
codes" checks the code laws on every pair of orders. It also checks
that a sparse row of 20,000 columns reads back each order it stored.
