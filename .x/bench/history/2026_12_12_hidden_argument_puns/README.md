# Checking hidden argument patterns

Compare `b2d7aa71` with the [hidden argument pun implementation](../../../decisions/0649_hidden_argument_puns.md)
on an Apple M5 with macOS 26.6.2. Both executables use the same pinned
OxCaml switch and Dune profile. Discard three warmup runs and report the
median of 19 fresh checker processes for each executable, alternating
their order. Peak RSS comes from `/usr/bin/time -l`.

The generated module checks 256 functions with two positional implicit
patterns each, with an equality evaluating every function. The module
uses the default option setting in both builds. All three workloads
produce identical stdout in both executables.

| Workload | Definitions | Median elapsed ms, baseline / candidate | Median peak RSS KiB, baseline / candidate |
| --- | ---: | ---: | ---: |
| Positional implicit patterns | 512 | 8.27 / 8.26 | 18,240 / 18,224 |
| `Data.Nat.Base` | 77 | 21.30 / 21.13 | 21,984 / 21,984 |
| `Function.Bundles` | 1,021 | 38.02 / 37.99 | 29,280 / 29,232 |
