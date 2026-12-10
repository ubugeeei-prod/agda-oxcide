# JSON string scanning and allocation

The baseline is `b38232a`. Both production binaries were built from
independent snapshots in release mode with the pinned OxCaml 5.4.0-ox9
compiler on an Apple M5 running macOS 26.6.2.
[Environment and fixture digests](environment.json) identify the two binaries
and the inputs.

## Native entrypoints

The LSP inputs are the same framed sessions defined in the
[bottleneck survey](../2026_12_10_bottleneck_survey/README.md). The check
control loads `Algebra/Bundles.agda` from the pinned standard library.
Both variants exited successfully and produced byte-identical stdout and
stderr for every workload.

| Workload | Before wall, mean ± σ (ms) | After wall, mean ± σ (ms) | Median instructions (M), before → after | Median peak RSS (MiB), before → after |
| --- | ---: | ---: | ---: | ---: |
| LSP 100 same-byte updates | 4.97 ± 0.10 | 4.20 ± 0.08 | 99.5 → 83.3 | 11.9 → 11.0 |
| LSP 100 edits to the last definition | 45.32 ± 0.42 | 45.28 ± 1.07 | 1095.1 → 1079.3 | 19.9 → 19.7 |
| LSP 100 formatting requests | 2.84 ± 0.05 | 2.83 ± 0.06 | 44.1 → 43.7 | 8.7 → 8.7 |
| Check `Algebra/Bundles` | 39.58 ± 0.22 | 39.47 ± 0.32 | 679.0 → 678.5 | 29.3 → 29.3 |

Hyperfine 2.0.0 used direct execution, 5 warmups and 31 samples per
binary. A separate run used 5 warmup pairs and 80 measured pairs, with
the first binary balanced and shuffled. The intervals are 95% percentile
bootstrap intervals of the median within-pair wall differences, after minus
before. This run helps distinguish timing shifts from changes in host load
between hyperfine batches.

| Workload | Paired median wall difference (ms) | 95% interval (ms) |
| --- | ---: | ---: |
| LSP same-byte updates | −0.796 | [−0.818, −0.741] |
| LSP last-definition edits | −0.776 | [−0.924, −0.472] |
| LSP formatting | −0.016 | [−0.057, 0.000] |
| Check `Algebra/Bundles` | +0.107 | [−0.052, +0.380] |

These LSP timings cover the entire pipelined session, including startup
and shutdown. Changed updates still run the existing document analysis.

To repeat a comparison, keep a release binary from each revision and use
the same saved LSP stream for both:

```sh
hyperfine -N --warmup 5 --runs 31 --input lsp_noop.frames \
  --metrics time_wall_clock:ms,time_cpu:ms,instructions:M,memory_peak_resident:MiB \
  --export-json lsp_noop.json -n before './before lsp' -n after './after lsp'
```

## Isolated JSON parsing

The driver calls `Json.parse` on a JSON string repeatedly in one native
process. It checks the sum of decoded byte lengths and takes the difference
of `Gc.allocated_bytes ()` over the loop. After warmup, a batch parses
5,000 strings, or 300,000 for the short method name. Hyperfine timed 21
batches per variant after 4 warmups. Microbenchmark binaries compile
`Utf8`, `Build`, and `Json` from each revision with
`ocamlopt -O3 -g -zero-alloc-check all -alert @unsafe_multidomain`.
The isolated baseline used the byte-identical library sources at
`a14b938`.

| Input | OCaml heap bytes/op, before → after | Batch median wall (ms), before → after |
| --- | ---: | ---: |
| `Json.String` containing the 128-definition Agda fixture | 24,456 → 8,016 | 92.25 → 57.26 |
| 8,192 unescaped ASCII bytes | 8,328 → 8,304 | 73.75 → 11.52 |
| 1,024 repetitions of `\u0020\n` | 6,280 → 2,160 | 180.18 → 127.41 |
| 512 escaped surrogate pairs | 6,280 → 2,160 | 92.83 → 70.52 |
| 819 repetitions of raw `∀⇒😀` | 8,320 → 8,296 | 53.08 → 42.86 |
| `textDocument/didChange` | 152 → 128 | 19.71 → 9.22 |

The first prototype sized and replayed escapes with the old scalar path.
Although allocations fell, a dense Unicode-escape workload was slower.
The final version reads four hex digits together, skips empty span copies,
and writes ASCII escapes in place in the already-sized destination.

An additional comparison of 4,500 generated valid and malformed JSON
strings matched values and error offsets and messages byte for byte.
The colocated cases cover escape, UTF-8, ASCII control, and end-of-input
behavior across word boundaries.

[Hyperfine samples](samples.csv) · [Paired wall samples](pairs.csv)
