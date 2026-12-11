# Space overhead after the major heap grows

[Decision 0506](../../../decisions/0506_large_heap_space_overhead.md)
keeps the one-shot `space_overhead` of 320 until the major heap exceeds
8 Mi words, then lowers it to 160 once. This entry compares a release build
of `agda-oxcide/bin/agx.exe` at `6424393` with the same tree plus the
change. Both used the pinned OxCaml `5.4.0-ox9` on a dedicated Blacksmith
testbox (`blacksmith-32vcpu-ubuntu-2404`, AMD EPYC, Linux 6.6). Each run is
`agx check --diagnostics compact --color never` with the standard-library
include. Instruction counts come from Valgrind 3.27.1 `cachegrind
--cache-sim=no`, CPU time from medians of `perf stat -e task-clock` over
alternating runs, and peak RSS from GNU `time`, which repeats exactly on
this host. The 12 roots are those of the
[session comparison](../2026_12_11_session_performance_dd5fbe1/README.md),
checked in its order.

| Workload | Jobs | Instructions M, before / after | Task clock ms, before / after | Peak RSS MiB, before / after |
| --- | ---: | ---: | ---: | ---: |
| 12 standard-library roots | 1 | 28,710.3 / 30,338.4 (+5.7%) | 1,924.4 / 2,010.7 (+4.5%) | 287.8 / 160.9 (−44.1%) |
| The same 12 roots | 4 | — | 2,618.4 / 2,758.5 (+5.3%) | 681.4 / 587.5 (−13.8%) |
| `Data/Nat/Properties`, `Function/Bundles`, `Algebra/Bundles` | 1 | 3,215.0 / 3,235.3 (+0.6%) | 219.7 / 220.2 (+0.2%) | 101.8 / 101.5 |
| `Data/Nat/Properties.agda` | 1 | 2,372.2 / 2,372.2 | — | 86.2 / 86.5 |
| `Algebra/Lattice/Properties/BooleanAlgebra.agda` | 1 | 1,376.1 / 1,376.1 | — | 54.8 / 54.8 |
| `Data/List/Properties.agda` | 1 | 3,988.6 / 3,987.9 | — | 119.4 / 119.4 |
| agda-categories `Categories/2-Category.agda` | 1 | 4,997.9 / 5,009.0 (+0.2%) | — | — |

Valgrind serializes domains, so it gives no instruction count for
`--jobs 4`. The 12-root serial batch, task clock, and RSS rows use 5 runs per
build; the three-module batch uses 7. Single modules never reach the
threshold, so their counts move by less than 0.03%. The three-module batch
and agda-categories `2-Category` cross it late in the run.

On macOS 26.4.1 with an Apple M5 Pro, the same build checked the 12 roots
in 33,417 M and 33,462 M instructions with peak RSS of 166.2 and 171.3 MiB.
With `OCAMLRUNPARAM=o=320`, which reproduces the fixed setting, it took
31,825 M and 31,762 M instructions and peaked at 302.2 and 300.9 MiB. macOS
reports a higher peak than Linux for the same heap. `Data/Nat/Properties`
and the three-module batch peaked within 0.2 MiB of the fixed setting.

Every run of every workload gave the same stdout, diagnostics, and exit
status with both builds. All 1,187 standard-library modules, one per
process, gave identical output and exit status, 850 exit 0 and 337 exit 1.
That is expected: the change only adjusts a collector parameter.

[Linux samples](linux.csv) · [Task-clock samples](task_clock.csv) ·
[macOS samples](macos.csv) · [Threshold candidates](thresholds.csv)

## Explanation of the serial-batch peak

The [decision](../../../decisions/0506_large_heap_space_overhead.md) records
the cause. No checker state is retained unexpectedly. With `o=320`, the
major heap of a long serial batch approaches four times its live data:
33.7 Mi words at the end of the 12-root batch, against 14.9 Mi words at
`o=80`. Single-module checks end before the heap reaches that bound.

## Variants not kept

- The minor heap size, on the build at `5dab95f`. Over 11 alternating runs at
  `s=256k`, `512k`, the default `1M`, and `2M` words, the default had the
  lowest task clock on `Data/Nat/Properties`, the three-module batch,
  `BooleanAlgebra`, and agda-categories `2-Category`. `4M` and `8M` retired up
  to 3.3% fewer instructions but raised peak RSS by up to 60%.
  [Task-clock samples](minor_heap.csv) · [Instruction samples](minor_heap_instructions.csv)
- A fixed `o=160` cut the 12-root peak to 148 MiB but retired 5.5% more
  instructions on `Data/Nat/Properties` and 7.9% more on the three-module
  batch.
- Thresholds of 12, 16, and 24 Mi words kept a 199 to 259 MiB peak on the 12
  roots. A lower value of 120 cost 3% more instructions than 160 for a similar peak.
