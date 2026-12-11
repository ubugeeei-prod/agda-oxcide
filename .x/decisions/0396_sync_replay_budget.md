# Sync replay budget

`Sync.latest_source` replays the changes of one `didChange` message. It
reads at most 4096 changes, and each ranged edit is charged the bytes of
the source it reads and of the source it writes out of 64 MiB of work,
with the result also bounded by `Workspace.source_byte_limit`. These
bounds keep one message from doing unbounded copying.

[`sync.agda`](../../agda-oxcide/lsp/sync.agda) models sources by their
byte lengths and a ranged edit by the bytes it removes and inserts, and
follows the checks of `apply_range` in order. It proves:

- `range-capped`: a ranged edit that succeeds writes a source within the
  byte limit.
- `range-charge`: the bytes it reads, the bytes it writes, and the work
  left add up to the work it started with.
- `replay-charge` and `within-budget`: a replay that succeeds charged
  exactly the work it consumed, so the bytes read and written by all of
  its ranged edits never exceed the 64 MiB budget.
- `replay-count`: a replay that succeeds read no more changes than it
  was allowed.

The model replaces OCaml's `work - length < 0` and
`added > limit - retained` with natural-number comparisons; they agree
because every quantity is a non-negative length far below `max_int`. The
model reports an out-of-range edit before the budget check, while the
implementation may report either first, so only successful replays are
characterized. UTF-16 position resolution, the position index, and the
bytes themselves are not modelled. This is a specification proof about
the model, not a refinement proof of `sync.ml`.

The executable conformance test "should bound the changes and edit work
of one message" accepts 4096 whole-text changes and rejects 4097, and
after a 1 MiB whole text accepts 31 one-byte insertions and rejects 32:
the k-th insertion costs 2 MiB + 2k + 1 bytes, so the model predicts that
boundary exactly.
