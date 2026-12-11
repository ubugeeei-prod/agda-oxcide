# Parallel batches cover every slot

With more than one worker, `Parallel.map_with` claims batch numbers from
an atomic counter below `batches = ((count - 1) / batch) + 1`, and batch
`block` writes the slots from `block * batch` below
`min count (block * batch + batch)`. The results are read back by index,
and an empty slot fails with "Parallel.map: missing result". The
existing model proved that claims publish to their own slots in any
order; it did not show that the batches hold every slot.

[`parallel.agda`](../../lib/parallel/parallel.agda) now takes
`batch = suc b` and `count = suc c` and, with `/` from Agda's builtin
`div-helper`, proves:

- `div-mod` and `mod-below`: Agda's division accounts for every unit and
  leaves a remainder below the divisor (the standard library's lemmas).
- `in-window`: every index lies in the window of batch `index / batch`.
- `unique`: two batches whose windows hold the same index are the same.
- `claimed` and `covers`: for every index below `count`, that batch is
  below `batches`, so every slot is written by exactly one claimed batch,
  and the missing-result branch is unreachable once every claim completes.

`batch >= 1` holds because the code takes `max 1 …`; `count >= 1` holds
on this path because there is more than one worker. That OCaml's `/`
agrees with `div-helper` on these non-negative operands is assumed. The
atomic counter, the domains, and completion are covered by the existing
model's assumptions and the executable tests. This is a specification
proof about the model, not a refinement proof of `parallel.ml`.

The executable conformance test "should fill every slot at each batch
size boundary" maps lists of every size from 2 to 40 and around the
batch-size changes for two workers, and checks that each item ran once
and the results come back in order.
