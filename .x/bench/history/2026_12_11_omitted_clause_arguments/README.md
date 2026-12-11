# Clauses that return functions

The complete `f102778` corpus found nine standard-library roots whose first
diagnostic came from the equal-arity requirement in `Data.Nat.Show`. Replay
all nine after support for shorter clauses, using the same pinned fixture
revision `2a5a0dec0a3cb5c87468ce101388a513d39dbf10`.

`Data.Fin.Show` (3 definitions), `Data.Integer.Show` (1), `Data.Nat.Show`
(16), and `System.Console.ANSI` (48) now check in full.
Four others reach the dependent comparison in `Data.List.Membership.Setoid.Properties`
at 333:31. `Text.Printf` reaches the fixity in a renaming directive in
`Data.Float.Base` at 25:35. Every check completed. Agda 2.8.0 also accepted the
pinned `Data.Nat.Show` source and the colocated `clauses.agda` specification.
[Affected roots](affected.json)

Run fresh `agx check --jobs 1 --diagnostics compact --color never` processes
with the pinned standard-library source directory as an include path. Compare
the pinned OxCaml development executable from `238ac4d` with the one from
`18a82bf` on an Apple M5 Pro with macOS 26.4.1. The latter contains the clause
change, checked partial datatype aliases, and the statically linked CLIF dump
command. The comparison covers the combined change.

One warmup pair precedes six measured pairs per control. Run order alternates
and every pair produces identical output and status. Other builds ran during
collection. A monotonic clock measures wall time. macOS `/usr/bin/time -lp`
reports retired instructions and peak memory.

| Control | Median wall ms, before / after | Instructions M, before / after | Peak RSS MiB, before / after |
| --- | ---: | ---: | ---: |
| `Data.Nat.Base` | 49 / 62 | 228.15 / 232.98 | 19.70 / 19.86 |
| `Data.Nat.Properties` | 529 / 509 | 3,979.44 / 3,982.88 | 94.45 / 94.26 |
| `Function.Bundles` | 111 / 102 | 565.65 / 570.08 | 26.96 / 27.36 |
| `Algebra.Bundles` | 107 / 98 | 762.17 / 762.28 | 31.91 / 31.77 |

The smallest control retired 2.12% more instructions. The other controls
increased by 0.01% to 0.78%. [Paired samples](samples.csv)

For a startup control, 24 alternating pairs ran `agx --version` with
identical output. Median elapsed time rose from 8.43 to 8.80 ms. Retired
instructions rose from 30.50 to 34.32 million, close to the absolute increase
for `Data.Nat.Base`. [Startup samples](startup.csv)

Before executable SHA-256
`bc3ddde603bccafff039742f215314f5f2a3beb4f8a1da003e93327c79215969`.
After executable SHA-256
`4b1cd7e339324039b247d03fd55ad286e01f49cbe265df26a88f291944ca0fc9`.
