# Qualified names of applied definitions

Compare the native checker at `597f1e9b` with
[qualified names for existing module copies](../../../decisions/0610_qualified_names_of_applied_definitions.md).
Both builds use the pinned OxCaml toolchain on an Apple M5 with
macOS 26.6.2.

Each sample is a fresh `agx check` process including startup and file
loading. After three warmups, take 15 samples per executable in
alternating order. Peak RSS comes from `/usr/bin/time -l`.
Both executables return identical output for each workload.

The generated module applies a parameterized module 256 times and
checks an equality about a nested definition from each named copy.

| Workload | Definitions | Median elapsed ms, baseline / candidate | Median peak RSS KiB, baseline / candidate |
| --- | ---: | ---: | ---: |
| Named module applications | 770 | 6.14 / 6.31 | 13,072 / 13,168 |
| `Data.Nat.Base` | 77 | 18.64 / 18.67 | 20,448 / 20,528 |
| `Function.Bundles` | 1,021 | 33.52 / 33.51 | 27,376 / 27,456 |
