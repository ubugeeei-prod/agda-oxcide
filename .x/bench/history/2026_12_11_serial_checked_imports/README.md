# Sequential checking with a shared import

Compare `2993f7a` with the same checkout and the sequential cache opt-in
from [decision 0333](../../../decisions/0333_reuse_serial_imports.md).
Both binaries use the pinned OxCaml and Dune development build on an Apple
M5 Pro with macOS 26.4.1. The fixture is Agda standard library v2.4 at
`2a5a0dec0a3cb5c87468ce101388a513d39dbf10`.

Run a fresh `agx check --jobs 1 --diagnostics compact --color never`
process over 32 distinct modules in ascending numeric order. For each
integer `N` from 0 to 31, the source is `RootN.agda` with the following
contents.

```agda
module RootN where
open import Data.Nat.Base
U : Set₁
U = Set
```

Three warmup pairs precede eight measured pairs. Run order alternates.
Every invocation succeeds and produces identical stdout. A monotonic
clock measures launch-to-exit elapsed time. macOS `/usr/bin/time -lp`
provides instruction and resident-memory counts. Other builds ran on
the host during collection.

| Median | Before | With reuse |
| --- | ---: | ---: |
| Wall time | 1,101 ms | 253 ms |
| Retired instructions | 6,513 million | 1,779 million |
| Peak RSS | 24.3 MiB | 46.1 MiB |

The before executable SHA-256 is
`167ac4d92fbd44f2156c9d62a3f7ef9f43db346a8485194e8f37a50a7ca66e8a`.
The cache executable SHA-256 is
`8c7575d2468808e77917d099d59e27cad9cfbfd37f80e0db5b3631689942f581`.

In a separate byte-budget check, four roots of 16,770,335 bytes each
lead with a 7,864-byte shared import. Both binaries emit the same three
successful results and refuse the fourth import with exit status 3.
[Paired samples](base_samples.csv) · [Byte-budget replay](byte_parity.json)

## Larger sources

Six alternating pairs also checked the following inputs. Two warmup pairs
preceded each workload. Every invocation returned the same output and exit
status as its control. The 46 roots use the ordering from the
[standard library batch](../2026_12_11_parallel_stdlib_roots/roots.txt).

| Workload | Jobs | Wall ms, before / with reuse | Instructions M, before / with reuse | RSS MiB, before / with reuse |
| --- | ---: | ---: | ---: | ---: |
| 32 roots importing `Data.Nat.Properties` | 1 | 17,727 / 18,352 | 124,678 / 124,794 | 135.1 / 152.3 |
| 46 pinned roots | 1 | 6,836 / 6,489 | 46,359 / 46,365 | 124.6 / 127.3 |
| 46 pinned roots | 8 | 2,350 / 1,528 | 81,705 / 64,343 | 677.3 / 686.2 |
| `Data.Nat.Properties` alone | 1 | 394 / 372 | 3,965 / 3,964 | 93.8 / 93.7 |

Parallel and single-root checks execute outside the changed branch. Their
differences show the variation between invocations of those paths. The
32-root `Data.Nat.Properties` workload exceeds the checked-image limit,
so it cannot reuse the captured imports at the production setting.
A separate instrumented run measured a 13,358,725-byte image for that
import. [Larger workloads](large_samples.csv)

## Capacity probe

At `145d02d`, compare the production binary with an instrumented build
that uses a 16 MiB encoding buffer. Check the first eight roots from the
`Data.Nat.Properties` workload with one job. One warmup pair precedes six
alternating measured pairs. The probe reports the encoded size and the
427,844 kernel steps for its shared import. Stdout and exit status match.

| Median | Production | 16 MiB probe |
| --- | ---: | ---: |
| Wall time | 5,425 ms | 2,561 ms |
| Retired instructions | 31,778 million | 14,374 million |
| Peak RSS | 150.8 MiB | 474.7 MiB |

The production image limit is 2 MiB. The larger probe establishes the
throughput available from reusing this import and the memory cost of
restoring its current representation. [Capacity samples](capacity_probe.csv)
