# Test the boundaries of size-change closure

Keep [size-change tests](../../lib/size_change/size_change_test.ml) at the
public interface. The matrix and graph contracts expose the distinctions
the termination checker needs.

- Negative dimensions must fail even when the other dimension is zero.
  Otherwise an invalid allocation can hide a missing dimension check.
- Crossing either edge of the 128 by 128 square exceeds the dense cell
  budget. A sparse row can represent the largest supported column count
  with just two entries. Probe both ends of that row, then request one
  column beyond the limit and expect `Resource_exhausted`.
- Compose a sparse row selecting the only row of a two-column dense
  matrix. The result must keep both columns. Earlier mixed products
  passed even when the traversal skipped the final dense column.
- A cycle with an increase of one and a decrease of two distinguishes
  the default cutoff of zero from a cutoff of one. Only the latter retains
  the full decrease through closure.
- Replacing one call with successively weaker calls charges the default
  20,000-edge budget while keeping one matrix in the graph. This makes
  the boundary inexpensive to exercise.

## Evidence

Run `DUNE_JOBS=2 ./x mutate --timeout 2 lib/size_change` on `df483268` and
again with only the test changes. Both runs built every mutant.

| Tests | Mutants | Killed | Timed out | Survived |
| --- | ---: | ---: | ---: | ---: |
| Original | 334 | 301 | 5 | 28 |
| Extended | 334 | 310 | 5 | 19 |

`dune runtest -j 2 lib/size_change` passed all 25 cases. The compiler and
runtime allocation checks remain in place.

Some survivors are equivalent under the public contract. Saturating a
depth already at its limit returns the same depth. Making either side of
the small-square shortcut strict falls through to the same 16,384-cell
budget at the boundary. Other survivors deserve separate review. In
particular the tests cover small explicit composition limits and leave the
million-composition default untested. Keep timeouts separate from kills.
