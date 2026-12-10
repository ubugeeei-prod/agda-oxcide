# Share a checked import across workers

Base revision `d3812e8222496dde53d19c980d06dc6b3e8b4264`. The release
driver calls the production parser, elaborator, and `Parallel` scheduler.
It exercises an experimental first-import snapshot hook in the elaborator.
Builds used OxCaml `5.4.0-ox9`, Dune 3.22.2, and Capsule
`v0.18~preview.133.03+642` on a 10-core Apple M5 with 32 GiB RAM and
macOS 26.6.2 arm64.

| Variant | Reuse policy |
| --- | --- |
| Baseline | Elaborate each root with a fresh session. |
| Worker | Keep each worker's own first checked import closure. |
| Capsule | Reserve a producer under a Capsule mutex for each first import name. |
| Atomic | Reserve a producer using compare-and-set on an immutable association list. |

Both shared registries cap reservations at 16 keys and use the same
counting semaphore and atomic result for waiters. A `Capsule.Blocking_sync.Mutex`
guards only registry access. Reading sources, checking the producer's
root, restoring snapshots, and waiting happen outside its critical section.
The producer publishes after the root succeeds.

Only a root with an empty preamble, no module parameters, and a leading
import without arguments is eligible. The snapshot contains the imported
closure as checked in a fresh session, before the rest of the root runs.
Its cache inputs are the resolved paths and bytes of that closure in load
order. The consumer checks them with its own loader, restores private
state, and charges the number of recorded checker steps. It checks fresh
on a miss or a failed restored check. The snapshot uses `Marshal` without
closures, holds at most 8 MiB per image, and lives in the process.

## Results

Each row reports the median wall time in ms over 48 paired blocks with
all 24 variant orders used twice. Each launch ran the driver in a fresh
process. Every run matched the fresh baseline's output, including the
reported definition counts and remaining checker steps.

| Inputs | Jobs | Fresh | Worker | Capsule | Atomic |
| --- | ---: | ---: | ---: | ---: | ---: |
| 8 roots, same first import | 1 | 90.08 | 28.57 | 28.66 | 28.59 |
| 8 roots, same first import | 8 | 26.44 | 36.65 | 22.38 | 22.46 |
| 32 roots, same first import | 8 | 88.63 | 51.34 | 41.00 | 41.07 |
| 16 roots, four first imports | 8 | 24.67 | 32.85 | 21.24 | 21.17 |

The median within-block Capsule minus atomic change on the 32-root case
was +0.02 ms with a 95% percentile bootstrap interval of
[−0.41, +0.56] ms from 10,000 resamples. The eight-root multithreaded
interval was [−0.18, +0.08] ms. The first case had seven snapshot hits
in each cached mode. At eight jobs and eight roots, the worker cache had
zero hits and each shared variant had seven.

Hyperfine 2.0.0 ran four warmups and 20 samples per variant in separate
lanes and collected wall time, CPU time, retired instructions, and peak
RSS. For eight roots with eight workers, the Capsule registry reduced
mean CPU time from 147.0 to 44.2 ms and peak RSS from 115.2 to 70.6 MiB.
A single root took 13.2 ms and 18.3 MiB fresh, versus 16.3 ms and 37.3 MiB
with the Capsule prototype. The independent 24-root workload bypassed
the snapshot path and averaged 5.5 ms with either variant.

[Paired wall samples](paired.csv) · [Hyperfine samples](hyperfine.csv)

## Verification and reproduction

Apply [the trial patch](checked_import_probe.patch) to a disposable copy
of the base revision with `git apply --unidiff-zero`. Make the pinned
`capsule` package visible to Dune in that workspace and build
`probe/checked_import.exe` with `--profile release`.

Run the executable as
`checked_import.exe <baseline|worker|capsule|atomic> <jobs> 100000000 <stdlib/src> <files...>`.
The fixture standard library is at revision
`2a5a0dec0a3cb5c87468ce101388a513d39dbf10`.

- The eight shared roots are `Shared00.agda` through `Shared07.agda`,
  each opening `Data.Nat.Base using (ℕ)` and defining `id : ℕ → ℕ`
  with `id n = n`. Repeat the ordered list four times for 32 roots.
- The sixteen mixed roots are `Mixed00.agda` through `Mixed15.agda`.
  Cycle through plain imports of `Data.Nat.Base`, `Data.Bool.Base`,
  `Data.Unit.Base`, and `Relation.Binary.PropositionalEquality.Core`.
  Define `id : (A : Set) → A → A` and `id A x = x` in each.
- For the independent control, use the 24 dependent identity-chain roots
  in the [scheduler trial](../2026_12_11_capsule_scheduler/README.md).

`checked_import.exe verify` covers a hit, a transitive byte change at
the same path, a root that would introduce an import cycle, and a hit
after restoring matching bytes. A separate comparison covered 18
combinations of one or eight jobs, three step budgets including the
exact success threshold, and an invalid first or later root or all valid
roots. Every mode matched the fresh baseline on those cases. The driver
reports errors as observations and does not implement the production CLI
byte budget or its exit and diagnostic formatting policy.
