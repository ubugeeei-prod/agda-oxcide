# Shared import state in serial checks

Compare `7df7262` and its child `238ac4d` using the pinned OxCaml
development build on an Apple M5 Pro with macOS 26.4.1. Both use the
standard library at `2a5a0dec0a3cb5c87468ce101388a513d39dbf10`.

Run `agx check --jobs 1 --diagnostics compact --color never --include
<stdlib/src>` in a fresh process for each observation. For the shared
imports, check distinct modules `Root0` through `RootN` in numeric order.
Each contains a single import and the same small declaration.

```agda
module Root0 where
open import Data.Nat.Properties
U : Set₁
U = Set
```

The `Data.Nat.Base` batch uses the same sources with that import in place
of `Data.Nat.Properties`. The single-file control checks
`Data/Nat/Properties.agda` directly. One warmup pair precedes each batch.
Measured pairs alternate build order and assert identical stdout and exit
status. A monotonic clock measures process wall time. macOS
`/usr/bin/time -lp` supplies retired instructions and peak RSS. Other
build and test processes ran on the host during collection.

| Workload | Pairs | Wall ms, before / after | Instructions M, before / after | RSS MiB, before / after |
| --- | ---: | ---: | ---: | ---: |
| 8 roots importing `Data.Nat.Properties` | 6 | 4,309 / 1,230 | 31,510 / 8,711 | 139.0 / 126.2 |
| 32 roots importing `Data.Nat.Properties` | 3 | 14,179 / 1,591 | 125,097 / 11,743 | 155.2 / 155.7 |
| 32 roots importing `Data.Nat.Base` | 6 | 214 / 125 | 1,762 / 738 | 44.4 / 30.6 |
| `Data.Nat.Properties` alone | 6 | 576 / 567 | 3,990 / 3,994 | 93.9 / 94.2 |

The table reports medians. The 32-root `Data.Nat.Properties` batch
retired 90.6% fewer instructions and used 0.5 MiB more peak memory.
In a separate replay, both builds checked the first three roots and
refused the fourth import with exit 3 after reaching the cumulative
source-byte budget. [Samples](trunk_samples.csv) · [Byte-budget replay](byte_budget.json)

Before executable SHA-256
`96ce883ba36c0a47f4f423ad727c1d48112541768549cd6752b4b4822241d57b`.
After executable SHA-256
`bc3ddde603bccafff039742f215314f5f2a3beb4f8a1da003e93327c79215969`.

An earlier experiment checked whether a prefix fit a 16 MiB encoding before
retaining its structure in memory. Its 32-root `Data.Nat.Properties` batch
peaked at 409.2 MiB, up from 155.3 MiB at `acc4fcb`. The landed design
bounds admission by checked work, table entries, and dependency inputs.
[Admission experiment](encoded_admission_samples.csv) · [Decision](../../../decisions/0337_share_serial_import_state.md)
