# Sparse size-change matrices

[Decision 0302](../../../decisions/0302_store_known_size_change_cells.md)
records only known relations in wide call matrices. Branch parameter
values are collected on demand for large environments.

The workload is the [recursive case generator](../2026_12_11_recursive_branch_slots/README.md#workload).
Both builds check the same definition with 50 clauses. Release builds use
OxCaml 5.4.0-ox9 and Dune 3.22.2 on an Apple M2 Max with macOS 26.6.2.
The baseline is `a1311c3`. Each order uses two warmups and five
fresh-process samples.

| Outer parameters | Forward median ms, baseline / candidate | Reverse median ms, baseline / candidate |
| ---: | ---: | ---: |
| 128 | 11.75 / 9.78 | 11.85 / 9.43 |
| 1,024 | 105.38 / 21.36 | 103.93 / 21.63 |
| 4,096 | 1,233.37 / 110.10 | 1,238.23 / 113.09 |

At 4,096 parameters, fresh checks are 10.95–11.20× faster. Median CPU
time falls from 1.23 seconds to 108–111 milliseconds. Median peak RSS
falls from 84.05 MiB to 36.09 MiB. At 128 parameters, peak RSS rises
from 14.95 to 15.22 MiB while the median check gets faster.

[Scaling samples](scaling_samples.csv)

## Fresh checks with Agda 2.8.0

Both checkers accept the 128-parameter recursive workload. The agx lane
uses the release build of `0611da1`. Agda 2.8.0 checks from source with
`--no-libraries --safe --ignore-interfaces` and includes the directory
containing the generated file. Each order records three fresh processes
per checker after one warmup.

| Order | agx wall | Agda wall | agx CPU | Agda CPU | agx peak RSS | Agda peak RSS |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| agx first | 9.93 ms | 10.986 s | 8.97 ms | 10.976 s | 15.22 MiB | 1,317.34 MiB |
| Agda first | 9.81 ms | 10.947 s | 8.88 ms | 10.946 s | 15.22 MiB | 1,317.33 MiB |

On this generated workload, agx checks the file about 1,100× faster in
both orders. Median retired instructions are about 89 million for agx
and 124 billion for Agda.

[Source-check samples](agda_samples.csv)

## Standard-library controls

All 2,919 outcomes match the baseline. The 769 accepted modules still
check, and the corpus has zero incomplete results.

Each order uses three warmups and fifteen measured processes per lane.
Median instructions increase by 0.10–0.11% on `Data.Nat.Base` and
0.63–0.68% on `Algebra.Bundles`. They decrease by 0.03–0.06% on
`Function.Bundles`.

| Module | Forward median ms, baseline / candidate | Reverse median ms, baseline / candidate |
| --- | ---: | ---: |
| `Data.Nat.Base` | 27.09 / 26.68 | 27.33 / 26.98 |
| `Function.Bundles` | 59.65 / 59.11 | 60.37 / 59.44 |
| `Algebra.Bundles` | 79.30 / 80.62 | 79.88 / 79.66 |

[Standard-library samples](stdlib_samples.csv)
