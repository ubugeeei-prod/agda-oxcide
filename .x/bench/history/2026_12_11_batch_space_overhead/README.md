# Space overhead for one-shot checks

This curve chooses the major-heap `space_overhead` that one-shot checking
commands apply at startup. It uses the release build of
`agda-oxcide/bin/agx.exe` at `dc94a77` with the pinned OxCaml `5.4.0-ox9`
on an Apple M5 Pro with macOS 26.4.1. The runtime's default is 80. The
fixtures are pinned at standard library `2a5a0dec` and agda-categories
`02be9337`.

Each observation runs `agx check --diagnostics compact --color never` with
the standard library include, and the agda-categories include for that
workload, in a fresh process with `OCAMLRUNPARAM=o=N`. The three-module
batch checks `Data/Nat/Properties`, `Function/Bundles`, and
`Algebra/Bundles` in that order. `BooleanAlgebra` is
`Algebra/Lattice/Properties/BooleanAlgebra`. Every workload ran with
`--jobs 1` and `--jobs 4`. Each repetition visits the settings in a
different order. The first sweep covered 80, 120, 160, 200, and 320; a
second sweep repeated 200 and 320 alongside 240 and 280 on the standard
library workloads, and the table pools both sweeps. Every run of a
workload and job count produced the same stdout, diagnostics, and exit
status. The agda-categories module exits 1 with the same diagnostic at
every setting. macOS `/usr/bin/time -lp` supplies user CPU time, retired
instructions, and maximum RSS. Other agents' builds kept the host load
average between 40 and 110, so instructions are the primary measure.

| Workload | Jobs | `o` | Runs | Instructions M | Change | User CPU s | Peak RSS MiB | Change |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| `Data/Nat/Properties` | 1 | 80 | 5 | 3,127.6 | — | 0.470 | 81.3 | — |
| `Data/Nat/Properties` | 1 | 120 | 5 | 2,965.5 | −5.2% | 0.430 | 82.3 | +1.2% |
| `Data/Nat/Properties` | 1 | 160 | 5 | 2,785.7 | −10.9% | 0.420 | 82.5 | +1.5% |
| `Data/Nat/Properties` | 1 | 200 | 9 | 2,750.3 | −12.1% | 0.420 | 83.2 | +2.3% |
| `Data/Nat/Properties` | 1 | 240 | 4 | 2,730.9 | −12.7% | 0.420 | 83.7 | +3.0% |
| `Data/Nat/Properties` | 1 | 280 | 4 | 2,652.5 | −15.2% | 0.405 | 84.3 | +3.7% |
| `Data/Nat/Properties` | 1 | 320 | 9 | 2,662.8 | −14.9% | 0.400 | 84.9 | +4.5% |
| `Data/Nat/Properties` | 4 | 80 | 5 | 3,131.4 | — | 0.470 | 81.3 | — |
| `Data/Nat/Properties` | 4 | 120 | 5 | 2,966.7 | −5.3% | 0.450 | 82.2 | +1.2% |
| `Data/Nat/Properties` | 4 | 160 | 5 | 2,785.5 | −11.0% | 0.420 | 82.5 | +1.6% |
| `Data/Nat/Properties` | 4 | 200 | 9 | 2,751.3 | −12.1% | 0.420 | 83.0 | +2.2% |
| `Data/Nat/Properties` | 4 | 240 | 4 | 2,736.7 | −12.6% | 0.425 | 83.6 | +2.9% |
| `Data/Nat/Properties` | 4 | 280 | 4 | 2,651.7 | −15.3% | 0.400 | 84.3 | +3.7% |
| `Data/Nat/Properties` | 4 | 320 | 9 | 2,662.8 | −15.0% | 0.410 | 84.5 | +4.0% |
| Three modules | 1 | 80 | 5 | 4,119.9 | — | 0.630 | 91.8 | — |
| Three modules | 1 | 120 | 5 | 3,913.4 | −5.0% | 0.590 | 103.0 | +12.1% |
| Three modules | 1 | 160 | 5 | 3,861.5 | −6.3% | 0.590 | 109.4 | +19.1% |
| Three modules | 1 | 200 | 9 | 3,765.5 | −8.6% | 0.580 | 108.4 | +18.1% |
| Three modules | 1 | 240 | 4 | 3,641.6 | −11.6% | 0.590 | 111.2 | +21.1% |
| Three modules | 1 | 280 | 4 | 3,699.8 | −10.2% | 0.565 | 111.7 | +21.7% |
| Three modules | 1 | 320 | 9 | 3,547.7 | −13.9% | 0.540 | 101.1 | +10.1% |
| Three modules | 4 | 80 | 5 | 4,312.0 | — | 0.650 | 102.0 | — |
| Three modules | 4 | 120 | 5 | 4,225.9 | −2.0% | 0.610 | 103.9 | +1.9% |
| Three modules | 4 | 160 | 5 | 4,032.4 | −6.5% | 0.590 | 104.8 | +2.8% |
| Three modules | 4 | 200 | 9 | 3,763.1 | −12.7% | 0.590 | 105.3 | +3.2% |
| Three modules | 4 | 240 | 4 | 3,934.0 | −8.8% | 0.570 | 109.6 | +7.4% |
| Three modules | 4 | 280 | 4 | 4,345.0 | +0.8% | 0.605 | 116.4 | +14.1% |
| Three modules | 4 | 320 | 9 | 3,723.1 | −13.7% | 0.580 | 111.6 | +9.4% |
| `BooleanAlgebra` | 1 | 80 | 5 | 1,785.7 | — | 0.260 | 50.5 | — |
| `BooleanAlgebra` | 1 | 120 | 5 | 1,682.7 | −5.8% | 0.240 | 50.8 | +0.5% |
| `BooleanAlgebra` | 1 | 160 | 5 | 1,622.7 | −9.1% | 0.230 | 51.2 | +1.4% |
| `BooleanAlgebra` | 1 | 200 | 9 | 1,618.3 | −9.4% | 0.230 | 51.5 | +1.9% |
| `BooleanAlgebra` | 1 | 240 | 4 | 1,592.2 | −10.8% | 0.235 | 51.7 | +2.4% |
| `BooleanAlgebra` | 1 | 280 | 4 | 1,606.7 | −10.0% | 0.240 | 52.5 | +3.9% |
| `BooleanAlgebra` | 1 | 320 | 9 | 1,535.1 | −14.0% | 0.230 | 52.0 | +2.8% |
| `BooleanAlgebra` | 4 | 80 | 5 | 1,786.0 | — | 0.260 | 50.4 | — |
| `BooleanAlgebra` | 4 | 120 | 5 | 1,682.9 | −5.8% | 0.240 | 50.7 | +0.7% |
| `BooleanAlgebra` | 4 | 160 | 5 | 1,624.6 | −9.0% | 0.240 | 51.1 | +1.4% |
| `BooleanAlgebra` | 4 | 200 | 9 | 1,619.3 | −9.3% | 0.240 | 51.4 | +2.1% |
| `BooleanAlgebra` | 4 | 240 | 4 | 1,591.1 | −10.9% | 0.240 | 51.7 | +2.6% |
| `BooleanAlgebra` | 4 | 280 | 4 | 1,606.9 | −10.0% | 0.240 | 52.6 | +4.4% |
| `BooleanAlgebra` | 4 | 320 | 9 | 1,534.8 | −14.1% | 0.220 | 51.9 | +3.0% |
| agda-categories `2-Category` | 1 | 80 | 3 | 25,966.0 | — | 3.170 | 294.6 | — |
| agda-categories `2-Category` | 1 | 120 | 3 | 25,238.2 | −2.8% | 3.040 | 303.7 | +3.1% |
| agda-categories `2-Category` | 1 | 160 | 3 | 24,627.0 | −5.2% | 3.040 | 299.5 | +1.6% |
| agda-categories `2-Category` | 1 | 200 | 3 | 24,501.7 | −5.6% | 2.980 | 308.8 | +4.8% |
| agda-categories `2-Category` | 1 | 320 | 3 | 24,113.3 | −7.1% | 2.940 | 312.8 | +6.2% |
| agda-categories `2-Category` | 4 | 80 | 3 | 25,983.4 | — | 3.250 | 293.9 | — |
| agda-categories `2-Category` | 4 | 120 | 3 | 25,252.2 | −2.8% | 3.180 | 303.8 | +3.4% |
| agda-categories `2-Category` | 4 | 160 | 3 | 24,648.9 | −5.1% | 3.140 | 299.2 | +1.8% |
| agda-categories `2-Category` | 4 | 200 | 3 | 24,490.8 | −5.7% | 2.920 | 308.5 | +5.0% |
| agda-categories `2-Category` | 4 | 320 | 3 | 24,121.6 | −7.2% | 2.950 | 312.7 | +6.4% |

The table reports medians; changes are relative to 80 for the same
workload and job count. Serial runs repeat their instruction counts and
peak RSS to within 0.5%. Parallel runs of the three-module batch vary by
up to 10% in instructions and 15% in peak RSS between repetitions because
domain scheduling changes when collections run.

Instructions mostly fall as the setting grows, with the largest reductions
at 280 and 320. Peak RSS grows by at most 6.4% at every setting on the
single-module workloads. The serial three-module batch is the exception:
from 120 to 280 its peak RSS stays 11 to 20 MiB above the default, and at
320 the step is 9.3 MiB, or 10.1%. Its parallel run grows by 9.4% at 320.
At 320, every workload stays within about 10% of its default peak RSS
while retiring 13.7% to 15.0% fewer instructions on the standard-library
workloads and 7.1% fewer on agda-categories, so 320 is the knee chosen in
the decision record.

[Samples](samples.csv)
