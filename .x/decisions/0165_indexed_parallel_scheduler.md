# Publish parallel results into indexed slots

`Parallel.map` uses an immutable input array, an atomic batch counter, and one
nullable atomic output slot per item. A worker receives a unique batch index
from `Atomic.fetch_and_add`. It processes the items in that batch, then
claims another. Batch width grows with the number of items per worker, up to
sixteen. Small inputs retain fine-grained work sharing. The final batch ends
at the input length.

Workers publish each outcome before releasing their semaphore permit. The
caller takes batches as well and collects one permit per successfully started
worker, including itself. It then reads the slots from left to right. This
keeps the first failure in input order and reduces result assembly from a
sort to a linear pass. Resource use for the input array and result slots is
linear in the input length. The serial fallback handles lengths that exceed
the array capacity or leave insufficient room for the batch counter's final
out-of-range claims.

The colocated Agda model covers bounds, disjoint batch intervals, unique
claims, and order-independent publication to distinct slots. Native tests
exercise the runtime behavior. The model abstracts over machine integers,
atomic linearization, semaphore synchronization, and domain startup.

On the measured parallel scheduler workloads, aggregate heap allocation fell
by 78–87%. The tiny-callback workload with 16,384 items and eight workers
showed a 17% median paired time reduction after batching. The skewed workload
took 6% longer. Retired instructions on the paired release `agx check`
workloads changed by at most 0.45%. See the
[measurement record](../bench/history/2026_12_10_indexed_parallel_scheduler/README.md)
for all rows, including whole-process resource measurements.
