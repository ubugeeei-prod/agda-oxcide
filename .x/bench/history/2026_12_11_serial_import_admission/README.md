# Serial import admission

Compare release builds from `4cb7856` and the serial admission change
on Apple M5 Pro, macOS 26.4.1, with OxCaml 5.4.0+ox and Dune 3.22.2.
The standard library is pinned at `2a5a0dec0a3cb5c87468ce101388a513d39dbf10`.

Each fresh process runs `agx check --jobs 1 --diagnostics compact --color
never` with the fixture and standard-library include roots. A warmup
pair precedes alternating before and after pairs. Each measured run
returns exit status 0, and each pair produces byte-identical stdout.
Darwin `/usr/bin/time -lp` supplies elapsed wall time, retired
instructions, and peak RSS. Other build and test processes ran on the
host during measurement.

The one-off group contains `Cold00.agda` through `Cold07.agda`. Each
opens its own `Import00` through `Import07`, whose only declaration is
`data D : Set where d : D`. The shared group contains `Hot00.agda`
through `Hot07.agda`, each opening `Data.Nat.Properties`. Every root
adds `U : Set₁` and `U = Set` after the import. The one-off-only workload
uses 16 distinct roots and dependencies. The pinned batch follows the
[existing root order](../2026_12_11_parallel_stdlib_roots/roots.txt).

| Workload | Pairs | Median retired instructions | Median wall seconds | Median peak RSS MiB |
| --- | ---: | ---: | ---: | ---: |
| One-off imports, then shared import | 6 | 29,062,873,893 → 8,335,098,579 | 4.100 → 1.180 | 127.28 → 127.65 |
| Shared import, then one-off imports | 6 | 8,333,856,393 → 8,333,233,877 | 1.335 → 1.415 | 126.87 → 127.01 |
| One-off imports only | 6 | 45,518,389 → 46,189,447 | 0.010 → 0.010 | 6.18 → 6.19 |
| 46 pinned standard-library roots | 4 | 42,159,878,618 → 42,160,677,824 | 6.470 → 7.550 | 130.13 → 129.93 |

The shared import behind eight one-off keys uses 71.3% fewer retired
instructions. Wall time for the 46-root control varies across paired
runs, so its samples do not isolate a latency change. The shorter
controls report the platform timer's 0.01-second resolution.

With `--max-steps 1200000`, both builds check the first ten roots and
return exit status 3 at `Hot02.agda` with the same diagnostic.

Baseline SHA-256 `a3a5cb3438af26425ee7f89ab1a06950091f75d351075eb2bb53fa0ad9460d19`.
Candidate SHA-256 `957b4027a6f19062058ecb71218eb921d67bbcfc80876434ebc459e799518d8f`.

[Paired samples](samples.csv) · [Step-budget replay](step_budget.json)
