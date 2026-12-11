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
