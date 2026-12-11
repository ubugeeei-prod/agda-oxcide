# Use the same dashboard evidence locally and in CI

Both entry points now run `./x dashboard`. CI supplies an artifact path
with `--output`. The task uses the complete [pinned replay at
`f102778`](../bench/history/2026_12_11_fixture_compatibility_f102778/README.md).
The renderer checks the verification inventory hashes before publication
and rejects incomplete or dirty compatibility snapshots. The compatibility
card identifies the revision that supplied its 810 / 2,919 result.

The time panel uses the medians of the three paired serial checks of 32
roots importing `Data.Nat.Properties`. It reads the raw CSV from the
[shared import state comparison](../bench/history/2026_12_11_shared_import_state/README.md).
The label keeps the workload and sample scope with the displayed result.
Native tests exercise paired CSV selection and confirm that a stale
verification inventory leaves the published SVG intact.
