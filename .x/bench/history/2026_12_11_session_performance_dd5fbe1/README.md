# Checker performance from 4cb7856 to dd5fbe1

This comparison measures the 449 commits from
`4cb78560cb17cbad1c7dd91ca6d75cacbafd03d8` to
`dd5fbe16671bf14f7de20709b7fb1d4f2f926a27`. Both revisions were built as
release-profile `agda-oxcide/bin/agx.exe` with
`dune build --profile release --build-dir _build_release` in clean detached
worktrees, using the pinned OxCaml 5.4.0+ox switch on an Apple M5 Pro with
macOS 26.4.1. Release builds keep cross-module inlining, which development
builds disable with `-opaque`.

Each observation runs `agx check --diagnostics compact --color never` in a
fresh process with the standard-library include and, for agda-categories, its
include, against the pinned fixtures. Each workload starts with one warmup
pair. The measured pairs alternate build order. macOS `/usr/bin/time -lp`
supplies retired instructions, user CPU time, and maximum RSS. Other agents'
builds and tests kept the host load average between about 80 and 100, so
wall time is recorded in the samples but not compared. Retired instructions
are the primary metric.

## Equal outcomes

Every sample of these workloads exited 0, and both builds produced identical
stdout and stderr.

| Workload | Pairs | Instructions M, before / after | User CPU s, before / after | RSS MiB, before / after |
| --- | ---: | ---: | ---: | ---: |
| `Data/Nat/Properties.agda` | 7 | 3,679.1 / 2,628.8 (−28.5%) | 0.500 / 0.370 (−26.0%) | 89.6 / 84.7 (−5.5%) |
| `Data/Nat/Properties`, `Function/Bundles`, `Algebra/Bundles` | 7 | 4,881.8 / 3,492.8 (−28.5%) | 0.670 / 0.480 (−28.4%) | 115.0 / 105.2 (−8.5%) |
| `Algebra/Lattice/Properties/BooleanAlgebra.agda` | 7 | 2,263.8 / 1,506.7 (−33.4%) | 0.280 / 0.200 (−28.6%) | 55.1 / 52.0 (−5.5%) |
| agda-categories `Categories/Diagram/SubobjectClassifier.agda` | 7 | 2,241.8 / 1,669.5 (−25.5%) | 0.280 / 0.210 (−25.0%) | 59.8 / 56.5 (−5.6%) |
| 12 standard-library roots, `--jobs 1` | 7 | 42,868.6 / 30,647.1 (−28.5%) | 6.010 / 4.400 (−26.8%) | 145.9 / 237.5 (+62.8%) |
| The same 12 roots, `--jobs 4` | 7 | 68,461.1 / 52,637.9 (−23.1%) | 8.060 / 6.380 (−20.8%) | 541.6 / 570.4 (+5.3%) |

The table reports medians. The instruction ranges of the two builds do not
overlap for any workload. Within a build, the range is at most 1.2% of the
median for the single-file and three-module workloads and at most 0.4% for
the 12-root serial run. The parallel run varies more
(59,821–83,198 M before and 45,362–56,900 M after) because worker
scheduling depends on the host load.

Peak memory is a regression for the serial multi-root run. Checking 12 roots
with `--jobs 1` peaked at 231.2–239.2 MiB after the change, against
143.9–147.5 MiB before, although every single-file and three-module workload
used 5–9% less memory. The parallel RSS ranges overlap (515.3–597.2 MiB
before, 550.5–623.9 MiB after). This comparison does not identify which
commit caused the serial increase.

The 12 roots are `Data/Nat/Properties`, `Data/Fin/Properties`,
`Data/List/Properties`, `Data/Nat/DivMod`, `Data/Bool/Properties`,
`Data/Nat/GCD`, `Data/Product/Properties`, `Data/Sum/Properties`,
`Data/Maybe/Properties`, `Data/String/Properties`, `Data/Char/Properties`,
and `Data/Fin/Permutation`, checked in that order. All of them are accepted
at both revisions.

## Different outcome: agda-categories `2-Category.agda`

The earlier [release-profile comparison](../2026_12_11_checker_lane_release/README.md)
used `Categories/2-Category.agda`. That module exits 1 at both revisions,
but with different diagnostics, so its cost is not a comparison of the
same work. At `4cb7856` checking stops in an import at
`Categories/Functor/Properties.agda:30:71` (`Category C.o C.ℓ C.e is not
a function type, but it is applied`). That module is accepted at
`dd5fbe1`. At `dd5fbe1` checking proceeds further and stops at
`Categories/Functor/Construction/Constant.agda:33:12` (`unsolved
metavariable`). Over five pairs, the medians were 2,150.1 M and 5,374.9 M
instructions, 0.290 s and 0.680 s of user CPU, and 56.3 MiB and 118.8 MiB of
peak RSS. Most of the increase is likely due to the larger checked prefix,
so these numbers do not show a slowdown.
`Categories/Diagram/SubobjectClassifier.agda` replaces it in the table
above. It was the heaviest of five agda-categories modules that were accepted
at both revisions in a probe.

## Language server

`./x bench-lsp` ran four times on a dedicated Blacksmith Testbox,
`tbx_01m9jf66bh3v0n158nc96tnwyc` (`blacksmith-32vcpu-ubuntu-2404`, 32 AMD
EPYC vCPUs, 113 GB, Ubuntu 24.04.4, Linux 6.6.141 x86-64), in the order
`dd5fbe1`, `4cb7856`, `dd5fbe1`, `4cb7856`. The box was otherwise idle, and
each run synced a clean checkout of its revision. Each run takes 50 measured
exchanges per workload after 5 warmups. Frame byte counts match for the
shared workloads.

| Workload | `4cb7856` run medians, µs | `dd5fbe1` run medians, µs |
| --- | ---: | ---: |
| `stdio_4k` | 8.3, 8.7 | 8.5, 11.4 |
| `stdio_256k` | 144.9, 181.3 | 142.1, 174.8 |
| `outline_512` | 410.4, 422.8 | 413.8, 453.2 |
| `imports_disk` | 63.2, 58.4 | 59.7, 60.9 |
| `imports_overlay` | 38.9, 36.9 | 36.9, 36.8 |
| `edit_full_256k` | — | 171.5, 187.2 |
| `edit_range_256k` | — | 57.6, 44.4 |

The variation between runs of the same build is as large as the difference
between builds, so these runs show no measurable change in the shared
workloads. `4cb7856` has no edit workloads.

## Samples

[CLI samples](samples.csv) record workload, build, pair, exit status, a
digest of exit status, stdout, and stderr, wall, user, and system time,
retired instructions, and maximum RSS. The LSP files are the benchmark's CSV
output for each run: [`dd5fbe1` first](lsp_dd5fbe1_1.csv),
[`4cb7856` first](lsp_4cb7856_1.csv), [`dd5fbe1` second](lsp_dd5fbe1_2.csv),
and [`4cb7856` second](lsp_4cb7856_2.csv).

Before executable SHA-256
`ab9595a0bdf78782bb0843bd03472d910d6d69ad521987bd96695f7a885e4577`.
After executable SHA-256
`863e95a54404c7bc52e15cb56704c1ec7b4310440fa22a824c4811e8a2402769`.
