# Load eight byte lanes directly

The baseline is `9c02d65`. Both builds used the pinned OxCaml
`5.4.0-ox9` on an Apple M5 Pro with macOS 26.4.1. The standalone probe
compiled each version of `Scan` with `-g -O3 -zero-alloc-check all`.
Each batch checked its checksum and used `Sys.time` for process CPU time
and `Gc.allocated_bytes` for heap allocation. Each batch allocated the
same 80 measurement bytes.

Compare `Scan.swar` for a hit at offset 7 in a 15-byte string, a miss in
a 65-byte file URI, and a miss in 4,096 bytes. Each row has 11 alternating
pairs after two warmup pairs.

| Byte search | Baseline CPU ns/op | Eight lanes CPU ns/op |
| --- | ---: | ---: |
| Short hit | 10.86 | 9.58 |
| URI miss | 39.54 | 9.90 |
| Page miss | 2828.09 | 537.60 |

The printable probe scans a full page with quote and backslash delimiters.
A second comparison rotates the run order across the three masks for 18
measured batches after three warmup batches. Its medians are 1660.23,
1428.40, and 1326.23 ns/op for the baseline, split predicate, and combined
predicate. The combined predicate reduces the median paired CPU time by
20.36%. The first paired probe had noisier timing and its split predicate
had a higher median than the baseline. Both trials are retained.

The CLI comparison runs native development builds with
`agx check --diagnostics compact --color never --max-bytes 33554432`.
The three generated modules import `primShowString` and equality, and
prove the rendered result with `refl`. Plain has 4 MiB of `a`. Sparse
has 1, 1, and 2 MiB runs of `a` separated by `猫` and LF, then backslash
and quote. Dense repeats `猫😀Σ` 65,536 times. The control checks
`Data.Nat.Base` from the pinned standard library. All 18 pairs per input,
including three warmup pairs, agree on output and acceptance.

| Input | Baseline median ms | Combined median ms | Median paired wall change | Median retired instruction change |
| --- | ---: | ---: | ---: | ---: |
| Plain | 15.95 | 16.36 | +1.52% | −2.79% |
| Sparse | 17.68 | 17.45 | −0.91% | −4.89% |
| Dense | 16.28 | 16.16 | −0.47% | +0.03% |
| Standard library control | 24.18 | 24.21 | −0.27% | +0.04% |

The CLI peak RSS medians increase by 32 KiB. The measurements establish
the byte search's CPU improvement and fewer instructions for the printable
CLI workloads in this environment. The CLI wall changes vary by input.
[First probe](first_probe.csv) · [Printable mask comparison](printable_masks.csv) ·
[Final CLI pairs](cli.csv) · [Split predicate CLI trial](cli_split_trial.csv)
