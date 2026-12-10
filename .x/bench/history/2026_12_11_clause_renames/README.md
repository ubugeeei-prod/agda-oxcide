# Clause scope renaming

The baseline is `5d60a9d`. Separate release builds use the pinned OxCaml
5.4.0-ox9 switch, Dune 3.22.2, and hyperfine 2.0.0 on an Apple M5 running
macOS arm64. [Environment and hashes](environment.json) identify the
compiled artifacts and inputs. Both versions accepted the generated
checks and matched stdout and stderr byte for byte. For the identity
chain and wide application, their HIR also matched. 33 acceptances and
80 rejections sampled from the five pinned corpora matched exactly.

## In-process checks

Four process pairs alternate order. Each executable uses three warmup
batches and five measured batches with 128 operations each. Checksums
and workspace work counts match. Numbers are normalized per operation.

| Workload | Heap bytes, before → after | CPU median (µs), before → after |
| --- | ---: | ---: |
| Scan | 273,001 → 273,001 | 73.51 → 77.15 |
| Parse | 216,169 → 216,169 | 77.89 → 79.95 |
| Elaborate and type-check cached syntax | 1,695,313 → 1,680,977 | 206.87 → 206.69 |
| Fresh check | 2,184,497 → 2,170,161 | 370.28 → 375.30 |
| Changed workspace query | 2,185,497 → 2,171,161 | 395.30 → 396.93 |
| Source-level implicit arguments | 223,401 → 221,921 | 30.44 → 30.85 |

The typing stage saves 14,336 heap bytes per check. Timing also moves in
the lexer and parser controls, whose allocations match exactly.

## Native workloads

Hyperfine uses direct execution, five warmups, and 31 samples per version.
The [bottleneck survey](../2026_12_10_bottleneck_survey/README.md)
describes the 128-definition chain, the standard-library checks, and the
100-update LSP stream. The [argument checking
comparison](../2026_12_11_local_operands/README.md) describes the wide
application.

The captured-scope case defines a 48-argument function on `Nat` with 96
local one-argument definitions in a `where` block. The first local
definition returns the first outer argument. Each following definition
calls its predecessor. A proof reduces the final application and
checks the result by reflexivity. GC statistics printed at exit show
1,878,126 → 1,811,002 allocated words, a 3.6% decrease. Both runs reported
68,431 high-water heap words.

| Workload | Wall mean ± σ (ms), before → after | Median instructions (M), before → after | Median peak RSS (MiB), before → after |
| --- | ---: | ---: | ---: |
| Check the 128-definition chain | 2.59 ± 0.09 → 2.48 ± 0.04 | 37.95 → 37.92 | 7.22 → 7.20 |
| Check a 192-argument application | 2.72 ± 0.05 → 2.71 ± 0.04 | 39.72 → 39.71 | 8.17 → 8.16 |
| Check the captured scope | 7.95 ± 0.11 → 7.87 ± 0.10 | 127.83 → 127.06 | 12.62 → 12.38 |
| Check `Data/Nat/Base` | 13.97 ± 0.29 → 13.99 ± 0.21 | 216.73 → 216.74 | 18.88 → 18.89 |
| Check `Algebra/Bundles` | 40.73 ± 1.94 → 39.62 ± 0.27 | 678.40 → 678.10 | 29.50 → 29.47 |
| LSP 100 edits | 44.60 ± 0.40 → 44.08 ± 0.44 | 1075.83 → 1073.84 | 19.75 → 19.81 |

The following differences are from 80 additional pairs per workload
with shuffled, balanced execution order. The intervals are 95%
percentile bootstrap intervals of the median within-pair wall difference.

| Workload | Paired median wall difference (ms) | 95% interval (ms) |
| --- | ---: | ---: |
| Check `Data/Nat/Base` | −0.015 | [−0.093, +0.028] |
| Check `Algebra/Bundles` | −0.245 | [−0.350, −0.113] |
| LSP 100 edits | −0.609 | [−0.745, −0.434] |

The LSP timings are pipelined session totals. A discarded prototype used
stack-allocated rename buffers for the smallest contexts. Its edit-stream
median peak RSS moved from 19.7 to 20.8 MiB. The shipping version allocates
one exact-size rename buffer and reuses the unaffected scope suffix.

After the independent LSP exit-status change at `b4dce1d`, the same
edit stream returned identical output. A new 60-pair comparison on that
baseline measured a median difference of +0.098 ms, with a 95%
bootstrap interval of [−0.213, +0.384] ms.

[Hyperfine samples](hyperfine_samples.csv) · [Stage samples](stages.csv) ·
[Paired wall samples](pairs.csv) · [LSP exit-status follow-up](lsp_exit_status_pairs.csv)
