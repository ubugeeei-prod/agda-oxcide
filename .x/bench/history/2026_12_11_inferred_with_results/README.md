# Local with-function inference

Replay the 36 pinned standard-library roots that stopped at
`Data.List.Membership.Propositional.Properties:404:5` in the
[partial telescope replay](../2026_12_11_partial_function_telescopes/README.md).
The input is standard library v2.4 at
`2a5a0dec0a3cb5c87468ce101388a513d39dbf10`.

All 36 leave that diagnostic. Propositional membership properties checks
147 definitions. The other roots reach these first diagnostics.

| Roots | Location |
| ---: | --- |
| 27 | `Data.List.Relation.Unary.All.Properties:89:29` |
| 4 | `Data.List.Extrema:208:42` |
| 4 | `Data.List.Relation.Binary.Sublist.Heterogeneous.Properties:610:23` |

Every replay completed. [Per-root outcomes](affected.json)

Compare development builds on Apple M5 Pro, macOS 26.4.1. The control is
`3236552`. The candidate adds the local result inference and free-parameter
checks. Each observation runs a fresh `agx check --jobs 1 --diagnostics
compact --color never` with the pinned library include directories. Six
alternating pairs follow one warmup pair per control. Status and stdout
match within every control pair. Wall time is monotonic process elapsed
time. `/usr/bin/time -lp` records retired instructions and maximum RSS.
Other builds and corpus checks ran on the host.

| Control | Wall ms, before / after | Instructions M, before / after | RSS MiB, before / after |
| --- | ---: | ---: | ---: |
| `Data.Nat.Base` | 42.94 / 44.32 | 232.40 / 232.30 | 19.80 / 19.90 |
| `Data.Nat.Properties` | 517.86 / 525.96 | 3983.46 / 3983.82 | 94.38 / 94.88 |
| `Function.Bundles` | 88.90 / 94.78 | 569.99 / 568.28 | 27.12 / 27.24 |

The table reports medians. [Paired samples](samples.csv)

Before SHA-256
`00a21c7931e364f6f833512ed320ddb3f10b815728a693eec275448f5d349ed2`.
After SHA-256
`6718679ecb2f7969f1bf6c74fd7331960b4fd9f598b887749cd9a2828db082df`.
