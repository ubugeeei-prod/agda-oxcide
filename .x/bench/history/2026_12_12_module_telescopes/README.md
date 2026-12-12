# Checking module applications against their telescopes

Compare `56c5135f` with the [module telescope implementation](../../../decisions/0650_keep_module_telescopes.md)
on an Apple M5 with macOS 26.6.2. Both executables use the same pinned
OxCaml switch and Dune profile. Discard three warmup runs and report the
median of 19 fresh checker processes for each executable, alternating
their order. Peak RSS comes from `/usr/bin/time -l`.

The generated module applies 256 sections with two dependent parameters
and one definition each. An equality checks the value of the copied
definition for every application. All three workloads produce identical
stdout in both builds.

| Workload | Definitions | Median elapsed ms, baseline / candidate | Median peak RSS KiB, baseline / candidate |
| --- | ---: | ---: | ---: |
| Dependent module applications | 768 | 8.21 / 8.22 | 18,736 / 18,848 |
| `Data.Nat.Base` | 77 | 20.85 / 20.82 | 22,016 / 22,064 |
| `Function.Bundles` | 1,021 | 37.49 / 37.60 | 29,248 / 29,408 |
