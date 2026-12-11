# Tracking erased names in argumentless aliases

Compare native builds of `17ce0bc7` with and without the
[argumentless alias check](../../../decisions/0556_erasure_of_argumentless_aliases.md).
Both use the pinned OxCaml toolchain on an Apple M5 with macOS 26.6.2.

Each sample is a fresh `agx check` process including startup and file
loading. After three warmups, take 15 samples per executable with
alternating order. Peak RSS comes from `/usr/bin/time -l`.

Both executables report the same definition counts. The generated
file makes 768 aliases for a one-member module inside an erased
definition and uses each alias in a compile-time position.

| Workload | Definitions | Median elapsed ms, baseline / candidate | Median peak RSS KiB, baseline / candidate |
| --- | ---: | ---: | ---: |
| Erased argumentless aliases | 770 | 7.99 / 8.57 | 15,792 / 17,472 |
| `Data.Nat.Base` | 77 | 19.93 / 20.01 | 20,672 / 20,640 |
| `Function.Bundles` | 1,021 | 34.79 / 34.76 | 26,864 / 26,864 |
