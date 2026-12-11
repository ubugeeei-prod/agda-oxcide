# Pattern lambda captures

All [27 affected roots](affected.json) pass the lookup equality at
`Data.List.Relation.Unary.All.Properties:104:36`. Their first diagnostic is now
the implicit argument of `map-updateAt` at `269:44`. The two runs used the
same pinned standard-library revision `2a5a0dec0a3cb5c87468ce101388a513d39dbf10`.

The baseline is `b2a9113`, which includes dependent constructor index
refinement. The candidate is `4515744`. Both executables use the development profile of pinned OxCaml
`5.4.0+ox` on an Apple M5 Pro running macOS 26.4.1. Each run starts a fresh
`agx check --jobs 1 --diagnostics compact --color never` process with the standard
library source directory as an include root.

One warmup pair precedes six measured pairs per accepted control. The run
alternates executable order within each pair and requires identical successful
stdout. Wall time uses a monotonic clock. Instructions and peak memory come
from macOS `/usr/bin/time -lp`. The benchmark ran on a shared workstation.

| Control | Median wall ms, before / after | Instructions M, before / after | Peak RSS MiB, before / after |
| --- | ---: | ---: | ---: |
| `Data.Nat.Properties` | 779.43 / 806.89 | 4,008.52 / 4,010.99 | 94.23 / 94.32 |
| `Function.Bundles` | 161.72 / 126.24 | 575.51 / 576.26 | 27.19 / 27.13 |
| `Data.List.Relation.Unary.All` | 240.61 / 229.98 | 989.63 / 987.60 | 34.49 / 34.24 |

On the directly affected accepted module, median instructions fell by 0.20%
and peak memory fell by 0.72%. On the other controls, instructions rose by
0.06% and 0.13%. The slower wall time for `Data.Nat.Properties` was 3.52% above
its baseline median. [Paired samples](samples.csv)

Baseline executable SHA-256
`bbb92d4684122f31c731407bd7de5b856c1ddede4e829add5a1d6e4e9c980745`.
Candidate executable SHA-256
`034afac2bcd54a6ddc4ac956884aa03036f798fd3a9e43dce2648f63bc0fe1fd`.

A follow-up repeated `Data.Nat.Properties` with the same executable digests
and 2099-definition output after the parallel corpus run finished. Eight
alternating measured pairs followed one warmup pair. The median wall time
was 0.485 s before and 0.500 s after. Paired changes ranged from −60 to
+70 ms, with a median of −5 ms. Median retired instructions rose by 0.03%.
Every candidate-second pair tied or finished sooner. Three of the four
candidate-first pairs took longer.
[Follow-up samples](nat_properties_recheck.csv)
