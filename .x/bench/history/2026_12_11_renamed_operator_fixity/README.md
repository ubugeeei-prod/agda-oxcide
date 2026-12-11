# Renamed operator fixity

The eight roots in [affected.json](affected.json) advance past a fixity
annotation in a renaming directive. Six standard library roots then
require `Agda.Builtin.Word` through `Data.Word64.Base`. The two category
roots reach the category application in
`Categories.Functor.Properties:30:71`.

Use the pinned OxCaml development build on Apple M5 Pro, macOS
26.4.1. The baseline executable corresponds to `18a82bf`. The candidate
adds the fixity change to that source. The fixture revisions are
`2a5a0dec0a3cb5c87468ce101388a513d39dbf10` for the standard library and
`02be9337ad5bf0dedae84cefd58b11f25b18855a` for agda-categories.

Run fresh `agx check --jobs 1 --diagnostics compact --color never`
processes with both fixture include roots. One warmup pair precedes
six measured pairs for each accepted control. Alternate the order
within each pair and require identical successful stdout. Measure
wall time with a monotonic clock and record instructions and peak
resident memory from macOS `/usr/bin/time -lp`.

| Control | Median wall ms, before / after | Instructions M, before / after | Peak RSS MiB, before / after |
| --- | ---: | ---: | ---: |
| `Data.Nat.Show` | 900.0 / 931.7 | 6,992.93 / 6,991.51 | 140.59 / 140.68 |
| `Function.Bundles` | 68.8 / 66.5 | 566.54 / 568.11 | 27.14 / 27.04 |
| `Categories.Morphism` | 178.3 / 164.5 | 1,384.60 / 1,384.35 | 45.73 / 45.34 |

Median instruction changes range from −0.02% to +0.28%.
`Data.Nat.Show` took 3.53% longer by elapsed time in this run. The
other two controls took 3.30% and 7.73% less time. The
[paired samples](samples.csv) retain the individual timings.

Before executable SHA-256
`4b1cd7e339324039b247d03fd55ad286e01f49cbe265df26a88f291944ca0fc9`.
After executable SHA-256
`c7674bd1f0478cd92d524dcf112e0d1c877d4853198f8db512d1ec403c12b5b4`.
