# Reuse leading checked imports in parallel batches

Use an atomic registry in parallel `agx check` batches. Either implementation
of the registry in the [first-import trial](0213_checked_import_sharing_trial.md)
removed duplicate checks. The Atomic and Capsule variants had similar costs
for these operations, so the production checker uses the standard library.

The checkpoint is taken when a root's first declaration is an import
without module arguments, with an empty preamble and no root module
parameters. At that point the transitive import
closure has completed in a fresh environment. Keep its definition IDs and
ordered source inputs. Reusing the whole ordered closure preserves the
builtin and instance context that each import originally saw. A worker
validates the paths and bytes through its own loader and restores a private
arena. It pays the recorded kernel steps.
A consumer that cannot load or check with the image retries with a fresh
session. The CLI restores the byte allowance and replays the matching
prefix of load replies, keeping the source and location of the diagnostic.
If a recorded import names the consumer's root, check fresh to preserve
cycle detection. [Decision 0582](0582_leading_imports_after_options.md) also
admits leading OPTIONS pragmas and an import before the header.

The image is private to the running executable. Its abstract type permits
only images encoded from a checked session in the same process.
`Marshal` preserves sharing within that session. Closure encoding is
disabled, and if the representation cannot be copied the worker checks
normally. The cache never reads a snapshot from disk or accepts bytes from a
caller. Each image is limited to 2 MiB. The batch keeps at most eight names
and each saved prefix has at most 256 inputs and 1 MiB of source bytes.
Warm lookups read the completed publication without waiting.

Capture an image only after a second demand and only when the import spent
at least 1,024 kernel steps. Publish immediately after checking the import so
the remaining root declarations do not hold back other workers. An exception
before publication wakes any waiters without publishing an image.
Single-file checks, stdin, and serial checks with a cumulative budget keep
their original path.

The [production comparison](../bench/history/2026_12_11_parallel_checked_imports/README.md)
measured 86.94 → 41.69 ms for 32 roots with a common import at eight jobs.
The same runs compared output, resource errors, and input-order failure
reporting through `agx check`.
