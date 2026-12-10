# Run compatibility snapshots through the native developer tool

`./x corpus` builds the checker in the development profile and records
one independent `agx check` invocation per tracked `.agda` source in
the fixture's coverage roots. It uses the coverage include list when one
is present and the fixture include list otherwise. Gitlinks and checkout
revisions must match the manifest, including the fixtures used only as
include directories.

The collector writes each fixture's rows in path order and publishes
`results.json` after all rows are written and the inputs are rechecked.
The summary includes the source revision, working-tree status, fixture
revisions, manifest and executable SHA-256 digests, and resource limits.
Use clean checkouts for reproducible snapshots. The command retains
independent acceptance, rejection, resource, I/O, internal, timeout,
output-limit, and other process outcomes.

Explicit source rejection is a completed observation. An infrastructure
failure produces a nonzero collector exit and remains visible in the
retained snapshot. Use this command separately from ordinary tests and
the upstream Agda oracle.

The first replay matched all 36 historical Agda primitive fixture rows,
including the recorded checker statuses and diagnostic text. The checker
SHA-256 was `fcd35bb5039cf694817037f18284513d6ea7bb16de246856f335afa3c7c6a4b4`.
