# Observe worker startup independently of batch ownership

In Actions run 48940059133 on arm64 all observed items ran on one
domain. The parallel map contract leaves batch ownership to the
scheduler. A worker can finish all batches before another one claims
any, and two worker threads can run on the same domain. Extra arithmetic
in the callback cannot establish that both workers started.

Use map_with to observe each worker at initialization, before the first
claim. Count the calling thread and the other thread separately with
atomics. Request at most two workers and still check ordered results.
The single-worker case separately checks that every item stays on the
calling domain. This changes only the test. All 11 parallel cases pass
locally. The test assumes that the runtime can start one extra worker
when it advertises at least two domains.
