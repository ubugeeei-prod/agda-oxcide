# Checking erasure while settling typed metavariables

Compare native builds of `1e4423de` with and without the
[solution quantity check](../../../decisions/0561_erasure_in_inferred_solutions.md).
Both use the pinned OxCaml toolchain on an Apple M5 with macOS 26.6.2.

Each sample is a fresh `agx check` process including startup and file
loading. After three warmups, take 15 samples per executable in
alternating order. Peak RSS comes from `/usr/bin/time -l`.

Both executables check the same definition counts. The generated
module repeats 768 declarations whose inferred argument is a
parameterized constructor containing a reference to an erased
postulate in its erased field.

| Workload | Definitions | Median elapsed ms, baseline / candidate | Median peak RSS KiB, baseline / candidate |
| --- | ---: | ---: | ---: |
| Inferred constructor solutions | 773 | 8.23 / 8.31 | 16,928 / 16,928 |
| `Data.Nat.Base` | 77 | 18.86 / 19.01 | 20,512 / 20,512 |
| `Function.Bundles` | 1,021 | 34.27 / 34.19 | 27,552 / 27,472 |
