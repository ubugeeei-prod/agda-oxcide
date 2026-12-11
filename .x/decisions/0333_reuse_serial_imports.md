# Reuse leading imports in sequential checks

Sequential check requests with at least three inputs now pass one import
registry through their existing input loop. The second demand can publish
a checked import for the third. One or two inputs keep the direct path.
The parallel path continues to use its own registry and per-file allowances.

The input loop retains a single cumulative byte and kernel-step allowance.
Restoring an import image requires the same ordered paths and bytes through
the active loader and charges the recorded steps. A failed validation or
restore retries the original check. The cache uses the existing limits of
eight names, 256 recorded inputs per image, 1 MiB of source bytes per prefix,
and 2 MiB per image.

The CLI regression uses four roots with the same import. A tighter allowance
accepts the first three and reports resource exhaustion at the fourth.
The limit is three and a half times the measured cost of checking one
root by itself, so changes to kernel work do not move the asserted failure.
The fixture keeps enough imported declarations to publish a snapshot.
The Agda model proves that replaying the same charges preserves exhaustion
and remaining resources across the full list.

[Checked import registry](0216_parallel_checked_imports.md)
