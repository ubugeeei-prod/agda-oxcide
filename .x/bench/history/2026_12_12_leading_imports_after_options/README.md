# Leading imports after OPTIONS pragmas

[Decision 0582](../../../decisions/0582_leading_imports_after_options.md)
lets the serial and parallel import caches start from a leading import that
follows OPTIONS pragmas or precedes a module's parameters. It also lets the
parallel registry replace a name that was seen once.

The workload is the 62-root standard-library batch of the
[parallel scaling measurement](../2026_12_12_parallel_scaling/README.md), and
the method is the same: release builds of `632ccfa` and of `632ccfa` with this
change, on a dedicated 32-vCPU Blacksmith testbox. Wall and user time and
peak RSS come from GNU `time`. Each configuration ran 3 times and the table
gives medians. Every run printed the same sorted output and exit status.

| Jobs | Wall s, before / after | User s, before / after | Peak RSS MiB, before / after |
| ---: | ---: | ---: | ---: |
| 1 | 9.13 / 8.81 (−3.5%) | 8.80 / 8.53 | 741 / 815 |
| 2 | 6.07 / 6.10 | 9.90 / 9.85 | 1,275 / 1,156 |
| 4 | 4.58 / 4.62 | 11.66 / 11.47 | 2,052 / 2,154 |
| 8 | 4.07 / 4.05 | 16.16 / 15.79 | 3,378 / 3,252 |
| 16 | 3.64 / 3.71 | 23.56 / 23.19 | 4,062 / 3,780 |
| 32 | 3.63 / 3.78 | 34.83 / 34.02 | 4,325 / 4,375 |

Before the change no root of the batch had a leading import, because each
begins with an OPTIONS pragma. A build that printed each registry decision
found leading imports in 51 of the 62 roots with the OPTIONS rule alone, at 8
jobs. Nine roots that start with `Relation.Binary.Bundles` bypassed the
registry because one-time names had filled it. The eviction rule lets such a
name in. Seven roots start with `Level`, whose check takes fewer than the
1,024 steps worth capturing. The images of `Algebra` and `Algebra.Bundles`
exceed the 2 MiB limit, so their roots still check those imports themselves.

The serial batch gains 3.5% because the shared imports are a small part of
each root's closure. The parallel wall time does not change within noise.
The parallel batch is bound by the garbage collector, not by repeated import
checks; see the [round 5 parallel profile](../2026_12_12_parallel_gc_profile/README.md).

[Samples](scaling.csv)
