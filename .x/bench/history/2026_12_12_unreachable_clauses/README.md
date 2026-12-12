# Checking for unused clauses after coverage

Compare `5e899c6d` with the [unreachable clause implementation](../../../decisions/0651_check_unreachable_clause_bodies.md)
on an Apple M5 with macOS 26.6.2. Both executables use the same pinned
OxCaml switch and Dune profile. Discard three warmup runs and report the
medians of 19 fresh processes per executable, alternating their order.
Peak RSS comes from `/usr/bin/time -l`.

The generated module checks 256 functions with complete, reachable
zero and successor clauses, and an equality checking each function.
Both executables produce identical stdout on all three workloads.

| Workload | Definitions | Median elapsed ms, baseline / candidate | Median peak RSS KiB, baseline / candidate |
| --- | ---: | ---: | ---: |
| Reachable pattern clauses | 512 | 10.02 / 10.16 | 18,224 / 18,160 |
| `Data.Nat.Base` | 77 | 25.09 / 25.11 | 22,128 / 22,032 |
| `Function.Bundles` | 1,021 | 40.18 / 40.82 | 29,456 / 29,440 |
