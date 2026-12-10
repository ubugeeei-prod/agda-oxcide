# Capsule trial in the parallel checker

Keep the current atomic scheduler. The Capsule implementations preserved
checker output on the measured workloads. Batching lock acquisitions saved
0.61 ms on the eight-worker shared-import workload and added 18.47 ms on the
four-worker scheduler workload. The four-worker shared-import workload and
the eight-worker independent batch had no clear elapsed-time improvement.
See the [benchmark record](../bench/history/2026_12_11_capsule_scheduler/README.md).

[`Parallel.map_with`](../../lib/parallel/parallel.ml) gives each worker its
own state. A fetch-and-add on the work counter assigns disjoint batches.
Each result slot has one writer, and the caller reads the slots in input
order after the workers join. Capsule can enforce access to a shared table
under its lock. The scheduler already separates ownership by index and
does not need a transaction across the work counter and result slots.

The trial links the Capsule library that
[`Portable.Capsule` re-exports](https://github.com/janestreet/portable/blob/master/src/portable.ml).
The pinned standard library supplies domains, atomics, semaphores, and
mutexes. The external [Capsule library](https://oxcaml.org/documentation/parallelism/capsules/)
adds types for sharing mutable values under a capability associated with a
specific lock. The trial uses the available preview's
`Capsule.Blocking_sync.Mutex`. The package marks that backend deprecated in
favor of [Await](https://github.com/janestreet/await). The results describe
these two scheduler implementations and the tested backend.

An import cache shared across domains would need a value that remains
valid across checking sessions and a measurable reason to share mutable
coordination. The current parser interface also requires uncontended
access. The compiler rejects calling `Parse.declarations` directly on
`Parse.t @ shared`. A capsule could make an access to the payload safe
under a lock. Cache reuse still depends on the semantic inputs, resource
accounting, and failure rules described in
[Reuse checked imports](0193_reuse_checked_imports.md).
