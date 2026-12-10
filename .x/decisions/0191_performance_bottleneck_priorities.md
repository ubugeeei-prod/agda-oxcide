# 0191: Prioritize repeated checking and allocation

The [native bottleneck survey](../bench/history/2026_12_10_bottleneck_survey/README.md)
measures the published release entrypoints, worker scaling, workspace
recomputation, and CPU stacks with the pinned toolchain.

Measure import reuse first on multi-root checking. A batch of eight roots
with the same import uses 7.18 times as many instructions as one root.
Start by measuring how much is saved by reusing parsed dependencies.
Evaluate a checked dependency representation separately. Import resolution
depends on search roots and source identity, and elaborated definitions use
session-local IDs. Reused artifacts must carry a successful result and
preserve dependency invalidation, bounded memory, and resource behavior.

For editor latency, measure declaration-level reuse on a last-definition edit.
The existing document cache skips all three checking stages on identical
bytes. A changed revision runs all three stages across the file. A reuse
experiment needs cases for edits that change dependencies, diagnostics, and
visible goals as well as a late local edit.

Use allocation reduction as the first hypothesis for optimizing an individual
large module. The large standard-library sample spends at least 41% of its
main-thread leaf samples in GC, and a larger minor heap trades memory for
instructions. Preserve the real module as the end-to-end control alongside
smaller typing and allocation measurements. Track JSON decoding separately
for the full-text reuse path, where it accounts for 45% of sampled leaves.
