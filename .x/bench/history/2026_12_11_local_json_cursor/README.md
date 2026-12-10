# JSON cursor lifetime

Baseline `d2e9bd6`, candidate with a local reader and explicit recursive
dispatch. Both use the workspace's OxCaml `5.4.0-ox9` switch and native
release Dune build on an Apple M5, macOS arm64. The baseline and candidate
executables respectively have SHA-256
`7412ffbb918809c2bea2457f8ca03968d2c76a9dd9f2527d54de5b6056fcfbf6` and
`0192eaa91533da3e35ab5858cea72a9c64fedb4020322e9d35078623fca17ef4`.

## Allocation and correctness

The allocation test parses `null` 100,000 times and checks every result.
It rejects the baseline at 8,000,080 allocated bytes and passes the new
parser at 80 bytes of measurement overhead. On five other parsed string
fixtures the native process saves exactly 80 heap bytes per document with
the decoded byte counts unchanged. [Raw heap counters](heap.csv)

A separate differential run uses seed 20261211, 1,500 generated documents
with up to six nested arrays or objects, and one truncated and one
byte-substituted variant per document. All 4,500 cases produced identical
rendered values or diagnostic offsets and messages. The CLI completed both
editor workloads with identical stdout, stderr, and exit status.

## Native LSP

The [bottleneck survey](../2026_12_10_bottleneck_survey/README.md) defines the
same-text and changed-text streams of 100 pipelined updates. Hyperfine 2.0.0
used eight warmups and 41 direct process runs per version.
[Raw hyperfine samples](hyperfine.csv)

| Workload | Wall mean ± σ (ms), before → after | Median instructions (M), before → after | Median peak RSS (MiB), before → after |
| --- | ---: | ---: | ---: |
| LSP 100 same-text updates | 4.06 ± 0.09 → 4.09 ± 0.30 | 82.97 → 82.92 | 11.03 → 11.02 |
| LSP 100 changed-text updates | 45.44 ± 2.12 → 44.60 ± 0.40 | 1,074.10 → 1,073.85 | 19.81 → 19.80 |

An additional 80 balanced, shuffled process pairs per workload give median
within-pair wall differences of +0.007 ms for same-text updates and
+0.126 ms for changed-text updates. Their 95% bootstrap intervals are
[−0.030, +0.039] ms and [−0.078, +0.262] ms. These runs resolve the allocation
effect and leave the session latency difference within measurement noise.
[Raw paired samples](paired.csv)
