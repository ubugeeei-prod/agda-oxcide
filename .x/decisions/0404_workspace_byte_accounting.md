# Workspace byte accounting

A workspace keeps `bytes`, the total size of its open documents, and
`open_count`, and updates both in place on `open_document`, `change`, and
`close`. `check_size` admits a source only within `max_source_bytes` and,
with the other open documents, `max_total_bytes`. `Sync` replays ranged
edits against `source_byte_limit`, so the counters must stay exact: a
drift would either reject valid edits or let the total exceed its limit.

[`workspace.agda`](../../agda-oxcide/workspace/workspace.agda) models the
open documents as a list of sizes addressed by position. It proves:

- `admitted` and `admits-within`: `check_size` admits a source exactly
  when it fits both limits.
- `open-accounted`, `change-accounted`, and `close-accounted`: from an
  accounted workspace, each successful operation keeps `bytes` equal to
  the sum of the sizes and `open_count` equal to their number, both
  within their limits, and every size within the per-source limit.
- `change-within`: `change` admits every source up to
  `source_byte_limit`, so the limit `Sync` uses is exact.

OCaml's `bytes > max_total - (bytes - replacing)` is a natural-number
comparison in the model; the two agree while the invariant keeps every
quantity between zero and its limit. URIs, identities, versions, the
query graph, and ownership checks are not modelled. This is a
specification proof about the model, not a refinement proof of
`workspace.ml`.

The executable conformance test "should admit changes exactly up to the
source byte limit" fills a two-document workspace, checks the document
limit, accepts a change of exactly `source_byte_limit` bytes and rejects
one more for the total and then for the per-source limit, and checks that
closing a document returns its bytes.
