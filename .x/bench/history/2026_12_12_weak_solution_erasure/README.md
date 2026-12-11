# Weak positions in typed metavariable solutions

Compare the native checker at `bdf5f3ce` with
[weak erasure occurrence tracking](../../../decisions/0565_weak_erasure_in_inferred_solutions.md).
Both builds use the pinned OxCaml toolchain on an Apple M5 with
macOS 26.6.2.

Each sample includes startup and file loading. After three warmups,
take 15 fresh `agx check` samples per executable in alternating order.
Peak RSS comes from `/usr/bin/time -l`. Both executables exit
successfully with identical output for each workload.

The generated module repeats 768 declarations with a metavariable
whose inferred solution applies a postulate to an erased argument.

| Workload | Definitions | Median elapsed ms, baseline / candidate | Median peak RSS KiB, baseline / candidate |
| --- | ---: | ---: | ---: |
| Inferred applications | 772 | 8.40 / 8.52 | 16,960 / 16,960 |
| `Data.Nat.Base` | 77 | 19.57 / 19.42 | 20,544 / 20,464 |
| `Function.Bundles` | 1,021 | 34.91 / 34.99 | 27,456 / 27,408 |
