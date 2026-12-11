# HIR dump byte budget is exact

[`hir_dump.agda`](../../agda-oxcide/semantics/dump/hir_dump.agda)
modelled the dump budget with unit-cost emissions and modelled grouping
as a table. The native `reserve` refuses `length` bytes when
`length > max_bytes - used`, and `group` compares precedences with
OCaml's structural `>`.

The new section proves:

- `fits`, `refuses`: with `used ≤ max_bytes`, the subtraction test
  accepts exactly when `used + length ≤ max_bytes`.
- `emit-sound`: a run of emissions that succeeds uses exactly their
  total and stays within the limit.
- `emit-complete`: a run whose total fits succeeds.
- `group-rank`: the grouping table is `outer > own` on the declaration
  order `Arrow < Application < Projection`, which OCaml's structural
  comparison uses for constant constructors.

Truncated subtraction matches OCaml's `-` because `used ≤ max_bytes`.
The model omits text encoding, the node and depth limits, and the
separate name budget in `occurrences`. This is a specification proof
about the model. It is not a refinement proof of `hir_dump.ml`. The
existing executable test "should enforce exact limits on case trees and
metavariable solutions" is the conformance check. It requires success
at exactly the rendered byte count and `Output_limit` one byte below.
