# Checker performance from 4cb7856 to a73dd23

This comparison covers the 805 commits from `4cb78560` to `a73dd23a`, which
completed the fifth performance round. It measures the same workloads as the
[`dd5fbe1` comparison](../2026_12_11_session_performance_dd5fbe1/README.md),
with all three methods on one machine.

The after build is `7c77b92`: `fb271be` on `main` with the round's four
commits. Those commits landed as `a73dd23` after a rebase over three
upstream commits. Both revisions were built in the release profile with
`dune build --profile release`, using the pinned OxCaml 5.4.0+ox switch. They
ran on a dedicated 32-vCPU Blacksmith testbox (Ubuntu 24.04, x86-64) that
nothing else used.

- Cachegrind supplies retired instructions, one run per workload, with
  `--cache-sim=no`.
- `perf stat -e task-clock` supplies CPU time. The table gives the median of
  9 runs (5 for the 12-root batch), taken alternately from the two builds.
- GNU `time` supplies peak RSS and the parallel wall times.

Every sample in these tables exited 0. Both builds printed byte-identical output on every
workload in the tables.

| Workload | Instructions M, before / after | Task clock ms, before / after | Peak RSS MiB, before / after |
| --- | ---: | ---: | ---: |
| `Data/Nat/Properties.agda` | 3,300.9 / 2,476.0 (−25.0%) | 213.9 / 175.9 (−17.8%) | 90.5 / 90.8 |
| `Data/Nat/Properties`, `Function/Bundles`, `Algebra/Bundles` | 4,391.7 / 3,395.0 (−22.7%) | 284.1 / 239.4 (−15.7%) | 114.5 / 106.8 |
| `Algebra/Lattice/Properties/BooleanAlgebra.agda` | 2,017.3 / 1,426.4 (−29.3%) | 124.1 / 98.5 (−20.6%) | 56.8 / 58.0 |
| agda-categories `Categories/Diagram/SubobjectClassifier.agda` | 1,994.1 / 1,593.3 (−20.1%) | 123.7 / 107.4 (−13.2%) | 60.8 / 62.2 |
| 12 standard-library roots, `--jobs 1` | 39,371.4 / 31,460.7 (−20.1%) | 2,439.7 / 2,124.2 (−12.9%) | 157.2 / 207.8 (+32%) |

The 12 roots are those of the earlier comparison, checked in the same order.
The serial batch keeps more memory after `4cb7856`, as the earlier comparison
also found. Task-clock ranges of the two builds do not overlap on any
workload.

## Parallel batches

The 12 roots at every job count, medians of 3 runs:

| Jobs | Wall s, before / after | User s, before / after | Peak RSS MiB, before / after |
| ---: | ---: | ---: | ---: |
| 1 | 2.48 / 2.15 | 2.41 / 2.07 | 157 / 207 |
| 2 | 1.46 / 1.31 | 2.71 / 2.41 | 293 / 308 |
| 4 | 0.95 / 0.87 | 3.30 / 2.86 | 491 / 546 |
| 8 | 0.71 / 0.66 | 4.53 / 3.70 | 819 / 818 |
| 16 | 0.69 / 0.61 | 5.18 / 4.03 | 876 / 888 |
| 32 | 0.70 / 0.62 | 5.21 / 4.18 | 908 / 891 |

The 62-root batch of the
[parallel scaling measurement](../2026_12_12_parallel_scaling/README.md)
does not have the same outcome at `4cb7856`: a root fails there and the batch
exits 1. It is compared instead with `fb271be`, the base of this round's
commits. Medians of 3 runs, with identical output:

| Jobs | Wall s, `fb271be` / after | User s, `fb271be` / after | Peak RSS MiB, `fb271be` / after |
| ---: | ---: | ---: | ---: |
| 1 | 9.19 / 7.93 (−13.7%) | 8.96 / 7.70 | 741 / 694 |
| 2 | 6.21 / 5.23 (−15.8%) | 10.11 / 8.79 | 1,286 / 1,048 |
| 4 | 4.72 / 3.84 (−18.6%) | 11.92 / 10.29 | 2,410 / 1,961 |
| 8 | 4.03 / 3.26 (−19.1%) | 16.21 / 14.27 | 3,194 / 2,690 |
| 16 | 3.67 / 2.97 (−19.1%) | 23.66 / 20.48 | 4,117 / 3,343 |
| 32 | 3.54 / 2.80 (−20.9%) | 35.82 / 31.03 | 4,420 / 3,784 |

Speedup from 1 to 32 jobs went from 2.6× to 2.8×. The collector still sets
the limit ([profile](../2026_12_12_parallel_gc_profile/README.md)). The two
halves of all 1,187 standard-library modules, as two batches at 32 jobs, took
43.6 s and 29.4 s before and 35.1 s and 25.8 s after, with identical output.

[Instructions](instructions.csv) · [Task clock](task_clock.csv) ·
[12 roots in parallel](parallel_twelve.csv) ·
[62 roots in parallel](parallel_sixty_two.csv)
