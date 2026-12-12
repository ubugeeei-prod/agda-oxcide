# Collecting size constraints

The pinned OxCaml 5.4.0-ox9 compiled `lib/size_solver` at `93054d4b` and with
the collection change using `ocamlopt -O3 -zero-alloc-check all`. Both builds
ran on an Apple M2 Max (macOS 26.6.2) with the default OCaml GC settings.

The workload calls `Size_solver.solve ~hypotheses:[]` on a prepared list of
`n` copies of `1 ≤ X`. The comparisons survive simplification but share one
graph edge, so this measures how constraint collection scales independently
of graph width. Each solve must return the same single solution `X = 1`.
Each process warms up once and runs a full major GC before timing. The seven
paired rounds alternate which revision runs first. Each observation is the
mean of 25 solves at 32 and 512 constraints, five at 2,048, and two at 8,192.

| Constraints | Median CPU ms before | Median CPU ms after | Heap bytes before | Heap bytes after |
| ---: | ---: | ---: | ---: | ---: |
| 32 | 0.00776 | 0.00576 | 27,155 | 15,811 |
| 512 | 0.29392 | 0.07532 | 3,346,835 | 215,491 |
| 2,048 | 4.1308 | 0.2942 | 51,128,736 | 854,480 |
| 8,192 | 94.461 | 1.104 | 808,487,352 | 3,410,408 |

The measurement includes graph construction and solution validation, with
input construction outside the timer. It isolates the effect of repeatedly
collecting comparisons. Whole-project check time and peak RSS were outside
this run's scope.

[Raw paired samples](samples.csv)
