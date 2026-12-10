# Scope application checking scratch

The baseline is `d3fa824`. Both versions run on an Apple M5 with the pinned
OxCaml 5.4.0-ox9 compiler, Dune 3.22.2, and hyperfine 2.0.0. Release
binaries are built from separate snapshots. [Environment and binary
digests](environment.json) identify the inputs and artifacts.

## In-process typing

Six pairs of processes alternate order. Each process runs three warmup
batches and six measured batches of 128 operations. All checksums and
document-work counters match. Timing is normalized within each batch.

| Workload | Heap bytes/op, before → after | CPU median (µs/op), before → after |
| --- | ---: | ---: |
| Lexing | 273,001 → 273,001 | 77.65 → 75.70 |
| Parsing | 216,169 → 216,169 | 82.03 → 81.10 |
| Elaborate and type-check cached syntax | 1,703,265 → 1,694,097 | 219.00 → 217.52 |
| Fresh check | 2,192,449 → 2,183,281 | 391.60 → 388.79 |
| Changed workspace query | 2,193,449 → 2,184,281 | 416.98 → 415.95 |
| Implicit arguments | 222,409 → 222,185 | 32.95 → 32.07 |

The typing case allocates 9,168 fewer OCaml heap bytes per check. Lexing and
parsing show how much CPU time can move in stages that do the same work.

## Native entrypoints

Hyperfine executed the release binaries directly, with 5 warmups and
31 measured samples per version. The LSP timings cover the entire
pipelined session. The ordered batches showed more timing variance for
`Data/Nat/Base` after the change. A separate balanced and shuffled 80-pair
run measures the before-to-after difference within each pair.

| Workload | Wall mean ± σ (ms), before → after | Median instructions (M), before → after | Median peak RSS (MiB), before → after |
| --- | ---: | ---: | ---: |
| Check the 128-definition chain | 2.92 ± 0.10 → 2.87 ± 0.08 | 38.00 → 38.04 | 7.14 → 7.14 |
| Check a 192-argument application | 3.01 ± 0.10 → 2.98 ± 0.10 | 39.66 → 39.58 | 8.08 → 8.09 |
| Check `Data/Nat/Base` | 14.85 ± 0.24 → 17.59 ± 3.31 | 217.59 → 217.04 | 18.72 → 18.75 |
| Check `Algebra/Bundles` | 41.97 ± 0.98 → 42.62 ± 1.44 | 679.66 → 677.12 | 29.28 → 29.28 |
| LSP 100 edits | 47.85 ± 1.73 → 47.40 ± 0.96 | 1079.01 → 1077.10 | 19.59 → 19.66 |

| Workload | Paired median wall difference (ms) | 95% bootstrap interval (ms) |
| --- | ---: | ---: |
| Check `Data/Nat/Base` | −0.037 | [−0.095, +0.097] |
| Check `Algebra/Bundles` | −0.330 | [−0.681, −0.092] |
| LSP 100 edits | −0.495 | [−0.789, −0.338] |

## Workloads and checks

- The standard-library files are the pinned `Data/Nat/Base.agda` and
  `Algebra/Bundles.agda` inputs from the
  [bottleneck survey](../2026_12_10_bottleneck_survey/README.md).
- The same survey describes the 128-definition dependent chain and the
  LSP stream of 100 edits to its last definition. The wide application
  uses one function with 192 explicit `Nat` arguments, returning its
  first argument. It applies the function to the literals 1 through 192
  and proves that the result is 1.
- Before timing, each command's stdout, stderr, and successful exit were
  compared byte for byte. The dependent chain and the wide application
  produced matching HIR. On a stratified sample from the five pinned
  fixtures, 33 accepted files and 80 rejections matched exactly.

The variant that also moved the reversed planner state to the local
region reduced typing heap allocation by about 15%. In the 100-edit stream
its 31-sample median peak RSS grew from 19.7 to 21.3 MiB, so the retained
implementation scopes the checking scratch.

[Hyperfine samples](hyperfine_samples.csv) · [Stage samples](stages.csv) ·
[Paired wall samples](pairs.csv)
