# Static map serial marks

`Static_map.layout` tries displacements for a bucket group until every
proposed slot is empty and distinct. It does not clear its `marks` array
between attempts: each attempt takes the next `serial`, and a slot counts
as proposed when its mark equals the current serial. Record 0379 proved
placement with the marks read as a fresh list per attempt.

[`static_map.agda`](../../lib/static_map/static_map.agda) now models the
marks as a function from slots to serial numbers and runs the same checks
as `fits`. It proves:

- `serial-agrees`: when the stamps equal to the serial are exactly the
  marks of the list model, the stamped search returns the same verdict.
- `fresh`: stamps at or below the last serial form an empty set for the
  next serial.
- `serial-stamped`: an attempt, successful or not, stamps only with its
  own serial, so the bound holds for the next attempt.
- `serial-seek-agrees`: across any sequence of displacements, the
  stamped search chooses the same displacement as the fresh-list search.

The model does not cover the probe budget, `Retry`, seeds, or machine
integer overflow of `serial`, which is bounded by the probe budget. This
is a specification proof about the model, not a refinement proof of
`static_map.ml`. The executable test "should find every member of tables
of each size up to 300" builds a table of every size up to 300 and finds
each member; it is indirect evidence, since stale marks are not
observable from outside the build.
