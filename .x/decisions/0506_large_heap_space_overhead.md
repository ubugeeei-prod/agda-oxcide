# Lower the batch space overhead once the major heap is large

[Decision 0455](0455_batch_space_overhead.md) gave one-shot checks a major-heap
`space_overhead` of 320. Its curve covered single modules and a three-module
batch. The [session comparison](../bench/history/2026_12_11_session_performance_dd5fbe1/README.md)
later found that checking 12 standard-library roots serially, with
`--jobs 1`, peaked at 237.5 MiB, against 145.9 MiB before the change.

## Cause

No state is retained beyond what the batch keeps by design. Shared quotation
builds no table on any of these standard-library workloads, and at `o=80` the
three-module batch peaks within 0.5 MiB of a build without it. With `o=80`
set explicitly on macOS, the 12-root batch at `5dab95f` peaked at 165 MiB,
against 145.9 MiB at `4cb7856`. That 13% includes the import state that serial
batches keep by design, together with the 449 commits between the two builds.

A build that reports GC statistics at exit shows the cause of the rest on the
12-root batch. At `o=80` the major heap peaks at 14.9 Mi words (114 MiB) after
56 major cycles. At `o=320` it peaks at 33.7 Mi words (257 MiB) after 13. The
live heap grows as the batch keeps checked imports, and 320 lets the major
heap approach four times it. Single modules finish before the heap reaches
that bound. A long serial run does not.

## Decision

A one-shot check still starts at 320. At the end of each major cycle, the
executable root reads the major heap size with `Gc.quick_stat`. Once it
exceeds 8 Mi words (64 MiB), the root lowers `space_overhead` to 160, once.
`Cli.batch_space_overhead_at` holds the threshold and the lower value, and
`agx.ml` applies them, because the root owns runtime settings. An `o` that
the user passes through `OCAMLRUNPARAM` still disables both settings. The
language server and the other commands keep the runtime default.

## Evidence

The comparison used Valgrind instruction counts and GNU `time` peak RSS for
release builds on a dedicated Linux testbox. On these workloads the RSS is
the same from run to run. Candidates covered thresholds of 8, 12, 16, and 24
Mi words with lower values of 120 and 160, and fixed values of 120 and 160:

| 12 serial roots | Instructions M | Peak RSS MiB |
| --- | ---: | ---: |
| `o=320` | 29,037 | 289 |
| fixed `o=160` | 30,740 | 148 |
| fixed `o=120` | 31,940 | 189 |
| 8 Mi words, then 160 | 30,236 | 161 |
| 8 Mi words, then 120 | 31,185 | 152 |
| 12 Mi words, then 160 | 29,970 | 199 |
| 16 Mi words, then 160 | 29,608 | 200 |
| 24 Mi words, then 160 | 29,611 | 259 |

The switched variants in this table also contain the scope name comparison,
which removes about 1.2% of instructions. A fixed 160 would cost 4% to 8% more
instructions on single modules (`Data/Nat/Properties` 2,396 M to 2,527 M).
Switching at 8 Mi words leaves the single standard-library modules and
agda-categories `2-Category` unchanged, because their heaps stay below the
threshold. The three-module batch crosses it late. The
[measurements](../bench/history/2026_12_11_large_heap_space_overhead/README.md)
record the final paired comparison.

Every setting produced the same stdout, diagnostics, and exit status.
