# Checking do bindings and continuations

Compare `af017397` with the [do bind coverage implementation](../../../decisions/0648_check_do_pattern_coverage.md)
on an Apple M5 with macOS 26.6.2. Both executables use the same pinned
OxCaml switch and Dune profile. With three warmup runs discarded,
report the medians of 19 fresh checker processes for each executable,
alternating their order. Peak RSS comes from `/usr/bin/time -l`.

The generated module has 256 `do` blocks, each containing two variable
binds and one sequencing operation, with an equality that checks the
result of each block. Both executables return identical stdout on all
three workloads.

| Workload | Definitions | Median elapsed ms, baseline / candidate | Median peak RSS KiB, baseline / candidate |
| --- | ---: | ---: | ---: |
| Variable binds and sequencing | 514 | 8.13 / 8.09 | 18,080 / 18,096 |
| `Data.Nat.Base` | 77 | 21.10 / 21.08 | 22,032 / 22,000 |
| `Function.Bundles` | 1,021 | 38.22 / 38.25 | 29,328 / 29,312 |
