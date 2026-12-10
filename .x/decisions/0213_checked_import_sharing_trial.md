# Checked import sharing trial

The [production decision](0216_parallel_checked_imports.md) adopts the
Atomic registry for parallel checks with bounded snapshots and CLI budgets.

Continue evaluating checked import reuse. The experimental registry computed
each common import once per batch, even when several workers requested it at
the same time. With eight workers, 32 roots sharing an import took a median
88.63 ms with fresh sessions, 51.34 ms with per-worker reuse, 41.00 ms with a
Capsule registry, and 41.07 ms with an atomic registry. The Capsule and
atomic registries used the same wait mechanism and checked snapshot.
[Benchmark record](../bench/history/2026_12_11_checked_import_sharing/README.md)

The trial limits sharing to the transitive closure of the first import in
an otherwise fresh root. That boundary preserves definition identifiers
without renumbering them. Each worker validates the dependency bytes and
restores a private core. A completed snapshot represents a successful
check, and a candidate that fails while using it checks the root fresh
before returning a result.

Keep the trial out of the production path. It uses an in-process
`Marshal` image of the elaborator's current representation and a separate
driver for the same parser, elaborator, and scheduler. A single root paid
for that image without reusing it. The trial also leaves CLI byte-budget
accounting and general import placement to the production design.

The next design needs an explicit checked snapshot, a bound on retained
bytes across entries, and exact resource accounting through the real
checker entrypoint. The measured registry only reserves one producer per
key and publishes one completed value. The atomic implementation already
provides those operations. A Capsule becomes relevant if the registry
needs compound updates to shared coordination state.
