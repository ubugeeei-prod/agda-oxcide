# Dependent constructor indices

All 27 roots in [affected.json](affected.json) reach the lookup proof in
`Data.List.Relation.Unary.All.Properties:104:36`. Their previous first
diagnostic was the `--without-K` rejection of the second `here` pattern
at line 89, column 29. The new diagnostic compares the result of
`lookupAny` after selecting the `there` branch.

The baseline `39f45ec` includes inferred local with-function results.
The candidate `58c606e` adds proof-relevant refinement for nested
constructor indices. Both use the pinned OxCaml development build on
Apple M5 Pro, macOS 26.4.1, and the standard library revision
`2a5a0dec0a3cb5c87468ce101388a513d39dbf10`.

Run fresh `agx check --jobs 1 --diagnostics compact --color never` processes
with the standard library source directory as an include root. One warmup
pair precedes six measured pairs for each accepted control. Alternate the
order within each pair and require identical successful stdout. Measure
wall time with a monotonic clock, and take instructions and peak memory
from macOS `/usr/bin/time -lp`.

| Control | Median wall ms, before / after | Instructions M, before / after | Peak RSS MiB, before / after |
| --- | ---: | ---: | ---: |
| `Data.Nat.Properties` | 577.88 / 568.05 | 3,992.85 / 3,990.59 | 94.41 / 94.55 |
| `Function.Bundles` | 74.97 / 70.57 | 566.44 / 566.18 | 26.98 / 27.05 |
| `Data.List.Relation.Unary.All` | 92.08 / 90.90 | 973.75 / 972.41 | 34.10 / 34.17 |

Median retired instructions changed by −0.14% to −0.05%. Peak memory
rose by 0.14% to 0.23%. [Paired samples](samples.csv)

Before executable SHA-256
`4d4fb1d34c39eb729ff8903197d264f5bb07da79259361f05a1dbc18e53dd1f7`.
After executable SHA-256
`bbb92d4684122f31c731407bd7de5b856c1ddede4e829add5a1d6e4e9c980745`.
