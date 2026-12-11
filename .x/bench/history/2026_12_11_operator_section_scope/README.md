# Delayed operator section scopes

All [27 affected standard-library roots](affected.json) pass both
`map-updateAt` clauses in `Data.List.Relation.Unary.All.Properties`. Their first
diagnostic moves from `269:44` to `335:19`, where constructor checking reports
that it cannot decide `f x ≟ just x`.

Both measured executables use the same pinned standard-library revision
`2a5a0dec0a3cb5c87468ce101388a513d39dbf10`, the development profile of OxCaml
`5.4.0+ox`, an Apple M5 Pro, and macOS 26.4.1. The baseline is `4cb7856`. The
candidate adds the section scope guard to that baseline.

Each run starts a fresh `agx check --jobs 1 --diagnostics compact --color never`
process using the standard-library include directory. For each control, both
rounds start with one warmup pair followed by six measured pairs in alternating
order. Every pair returned identical successful stdout. Wall time comes from a
monotonic clock and retired instructions and peak memory come from macOS
`/usr/bin/time -lp`. Other work shared the workstation during the measurements.

| Control | Median wall ms, before / after | Instructions M, before / after | Peak RSS MiB, before / after |
| --- | ---: | ---: | ---: |
| `Data.Nat.Properties` | 670.74 / 697.97 | 4,032.69 / 4,033.35 | 94.95 / 94.91 |
| `Function.Bundles` | 112.73 / 112.75 | 575.58 / 575.67 | 27.20 / 27.23 |
| `Data.List.Relation.Unary.All` | 180.40 / 183.72 | 986.98 / 987.83 | 34.38 / 34.47 |

The combined median instruction increase was between 0.02% and 0.09%.
Median wall time on `Data.Nat.Properties` increased by 4.06% across both rounds
and by 2.49% in the second round. Median wall time on
`Data.List.Relation.Unary.All` increased by 1.84% across both rounds.
[First round](samples_first.csv) · [Second round](samples_second.csv)

Baseline executable SHA-256
`2ba83f056cc7be97b0013e31dda5e726e075af527b44c13ced5e9f1e62e259f1`.
Candidate executable SHA-256
`938b62128ef9236fc1d70b13c74a9d23e33787beee9932b85ce186e54336a293`.
