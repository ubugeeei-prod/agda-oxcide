# Where the parallel batch spends its time

The [parallel scaling measurement](../2026_12_12_parallel_scaling/README.md)
stopped near 2.6× on the 62-root standard-library batch. It named two
possible limits: repeated import checks and the runtime's stop-the-world
minor collections. This record profiles the release build of `632ccfa` on a
dedicated 32-vCPU Blacksmith testbox and finds that the garbage collector
sets the limit.

## Repeated import checks

The serial batch shares no more work than the workers do. Neither import
cache found a leading import in any of the 62 roots, because every root
begins with an OPTIONS pragma. With the
[OPTIONS rule](../2026_12_12_leading_imports_after_options/README.md), the
serial batch gains 3.5% and the parallel batch does not change. The leading
imports are a small part of each root's import closure. Sharing whole
checked modules across roots would need relocatable definition identifiers,
because a session numbers globals in load order.

## The collector

`perf record -e cpu-clock` over one batch, self time by symbol:

| Symbol | `--jobs 1` | `--jobs 32` |
| --- | ---: | ---: |
| `oldify_one` (minor promotion) | 17.5% | 19.7% |
| `pool_sweep` | 7.7% | 19.1% |
| `do_some_marking` | 14.0% | 8.7% |
| `oldify_mopup` | 3.4% | 1.3% |
| stop-the-world synchronization | — | 2.5% |
| All runtime symbols in the top 45 | 46.8% | 54.7% |

The checker's own top symbols are the evaluator, `Termination.shift`, and
`Term.lookup`. At 32 jobs the batch has about 4.3 GiB of heap live in the
domains together, and sweeping it grows from 7.7% to 19.1% of the time. A
minor collection stops every domain, so each domain also promotes the young
objects of the others' collections.

Simulating the measured single-root CPU times with the same dynamic
scheduling gives ideal wall times of 4.54 s at 2 jobs and 1.43 s at 8, against
the measured 6.07 s and 4.07 s. The slowdown per root, not the order of the
roots, sets the wall time.

## Space overhead

A larger major-heap space overhead makes collection cycles less frequent.
Medians of 2 runs, with identical output:

| `OCAMLRUNPARAM` | 8 jobs wall s | 8 jobs user s | 32 jobs wall s | 32 jobs user s | 32 jobs RSS MiB |
| --- | ---: | ---: | ---: | ---: | ---: |
| (default: 320, then 160 above 64 MiB) | 4.10 | 16.43 | 3.56 | 35.72 | 4,338 |
| `o=160` | 4.09 | 16.21 | 3.58 | 36.02 | 4,174 |
| `o=320` | 3.85 | 14.37 | 3.35 | 32.27 | 4,956 |
| `o=640` | 3.85 | 13.80 | 3.14 | 29.95 | 5,196 |
| `o=1000` | 3.80 | 13.54 | 3.27 | 30.19 | 5,304 |
| `s=1M,o=640` | 3.84 | 13.70 | 3.23 | 29.83 | 5,320 |

Raising the overhead to 640 saves 6% to 12% of the wall time for 20% more
memory. [Decision 0506](../../../decisions/0506_large_heap_space_overhead.md)
chose 160 for large serial heaps, and this record leaves that choice alone.
Fewer allocations per root remain the way to scale: the
[termination shift](../2026_12_12_termination_sharing/README.md) is one such
change.

[Space overhead samples](space_overhead.csv) ·
[`--jobs 1` profile](profile_jobs1.txt) ·
[`--jobs 32` profile](profile_jobs32.txt)
