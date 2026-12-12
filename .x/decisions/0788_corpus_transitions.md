# Compare verdicts for a pinned fixture

A net acceptance count can hide both a newly rejected file and a newly
accepted one. A completed check may also replace a timeout or a resource
failure. Compare a selected fixture by exact source path across two retained
snapshots and count all observed pairs of the collector's eight outcomes.
Keep the original verdict names. The count of incomplete checks on each
side uses the same rule as collection.

The comparison consumes the selected fixture's metadata and rows. Other
fixtures can differ in selection, so the report-wide totals are unsuitable
for this comparison. Verify the selected checkout pin, per-outcome counts,
accepted flags and file identities before producing output. A shared
manifest digest and matching arguments, roots and limits keep the inputs
comparable. The checker revision, executable digest, working tree state,
host and concurrency remain visible on each side. Each JSON file is read
under a 16 MiB limit and the owned parser's node and depth bounds.

This is a comparison of recorded verdicts. The checker is not rerun, and
the report makes no claim about diagnostic equality or oracle agreement.
Whether warning changes should be tracked separately remains open.

## Evidence

- The [documented command](../bench/README.md#compare-two-snapshots) found
  20 unchanged acceptances, 26 new acceptances and 57 unchanged rejections
  across 103 agda2hs files from `d2439b88` to `f584101b`.
- From the full run at `5035c396` to the focused run at `f584101b`, the
  81 agda2hs resource failures became 28 acceptances and 53 rejections.
  The retained snapshots are declared inputs of the regression test.
- `dune build -j 2 @.x/bench/runtest @.x/bench/fmt` passed. Tests exercise
  offsetting status changes, a completed failure, a different library mode,
  row reordering, missing and duplicate sources, unknown outcomes and
  inconsistent acceptance flags and counts.
