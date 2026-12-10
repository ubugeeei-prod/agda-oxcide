# Checked leading imports in the release CLI

Baseline `ca87ec8966d703cc1d561c335482bd4621f98013`. The two release
executables were built with OxCaml `5.4.0-ox9` and Dune 3.22.2 on a
10-core Apple M5 with 32 GiB RAM and macOS 26.6.2 arm64.
The standard library fixture is `2a5a0dec0a3cb5c87468ce101388a513d39dbf10`.

Launch each binary with
`check --jobs N --diagnostics compact --color never --include <stdlib/src> <files...>`.
For each workload, 32 paired blocks ran the two commands in balanced
shuffled order. Every timed launch matched the baseline's stdout, stderr,
and exit status. The table reports median wall times for each binary.

| Inputs | Jobs | Baseline | Candidate |
| --- | ---: | ---: | ---: |
| 8 roots with one shared import | 8 | 26.55 ms | 23.61 ms |
| 32 roots with one shared import | 8 | 86.94 ms | 41.69 ms |
| 16 roots with four shared imports | 8 | 24.86 ms | 23.28 ms |
| 8 roots with distinct expensive imports | 8 | 27.28 ms | 27.12 ms |
| 8 roots with one cheap import | 8 | 3.04 ms | 3.09 ms |
| 24 independent roots | 8 | 5.92 ms | 5.91 ms |
| 1 root with an expensive import | 1 | 14.48 ms | 14.58 ms |
| 8 roots with one shared import | 1 | 89.08 ms | 89.11 ms |

The median paired change for 32 roots was −44.61 ms, with a 95%
percentile bootstrap interval of [−45.54, −43.44] ms. For eight roots
with a cheap shared import, it was +0.05 ms [−0.01, +0.08]. The
intervals use 10,000 resamples of the paired blocks.

Hyperfine 2.0.0 ran four warmups and 16 measured invocations per binary
on the 32-root, mixed, and cheap workloads. For 32 roots, mean CPU time
fell from 561.7 to 154.6 ms and mean peak RSS was 154.8 and 154.0 MiB.

[Paired wall samples](paired.csv) · [Hyperfine samples](hyperfine.csv)

## Workloads

The shared and mixed roots follow the
[first-import trial](../2026_12_11_checked_import_sharing/README.md#verification-and-reproduction).
For the distinct-import control, each of eight roots begins with a
different local import. Each local module only imports `Data.Nat.Base`.
For the cheap control, eight roots each import one local module containing
its header and a padding comment. The independent roots are the
[identity-chain batch](../2026_12_11_capsule_scheduler/README.md#reproduce).

Outside the timing runs, 107 baseline comparisons matched exactly. They
covered combinations of worker count, low and usual step allowances, and
first or later failing roots. A serial request near 64 MiB exhausted its
cumulative source budget on an import, while the same request succeeded
with per-file parallel budgets. The in-memory checker regression also
validates a cache hit, changed bytes in a transitive dependency, a cycle
through the new root, and a too-small step allowance.
