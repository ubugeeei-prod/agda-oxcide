# Ordinary checking with IR dumps installed

Compare the before binary at `baf2995` with `2be9a85`, which adds the
lossless and HIR dump commands. Both are development-profile native binaries
from OxCaml 5.4.0+ox. The Apple M5 Pro host ran macOS 26.4.1. The test invokes
`agx check --jobs N FILE...` and never requests a dump.

Each file declares its own module and repeats the dependent identity signature
`chooseN : (A : Set) → A → A` and body `chooseN A x = x` with consecutive names.
The small control checks 16 files with 4 definitions each, the batch 256 files
with 4 each, and the dependent control 24 files with 96 each. Each row summarizes
11 alternating before/after pairs after three warmup pairs. Outputs matched
byte for byte in every pair. macOS `/usr/bin/time -l` reported CPU seconds,
cycle and instruction counters, and peak resident bytes for each process.

| Files × definitions | Domains | Instructions before | Instructions after | Peak RSS before, MiB | Peak RSS after, MiB |
| --- | ---: | ---: | ---: | ---: | ---: |
| 16 × 4 | 1 | 38,911,482 | 39,232,529 | 6.50 | 6.61 |
| 16 × 4 | 8 | 41,735,369 | 42,048,073 | 7.98 | 8.13 |
| 256 × 4 | 1 | 170,622,453 | 170,810,703 | 9.14 | 9.47 |
| 256 × 4 | 8 | 215,077,568 | 195,388,973 | 28.66 | 28.86 |
| 24 × 96 | 1 | 251,369,462 | 251,608,736 | 19.02 | 19.11 |
| 24 × 96 | 8 | 261,401,488 | 261,688,395 | 45.52 | 45.58 |

Five median instruction differences were within 0.84%. The parallel batch
tracked substantially different instruction counts across samples. Rounded
CPU medians were unchanged in all six comparisons. The native executable grew
by 137,024 bytes and median peak RSS grew by 0.06–0.33 MiB. These are
ordinary-check controls in one environment. [All samples](check.csv)
