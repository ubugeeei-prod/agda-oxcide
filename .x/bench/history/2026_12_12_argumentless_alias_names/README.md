# Quoted identities of argumentless aliases

Compare the native checker at `6c5b5734` with
[argumentless copy names](../../../decisions/0578_argumentless_module_copy_names.md).
Both builds use the pinned OxCaml toolchain on an Apple M5 with
macOS 26.6.2.

Each sample is a fresh `agx check` process including startup and file
loading. After three warmups, take 15 samples per executable in
alternating order. Peak RSS comes from `/usr/bin/time -l`.
Both executables return identical output for each workload.

The generated module declares 64 functions in a module, makes 64
argumentless aliases of it, and checks one equality through each alias.
The alias workload retains 4,096 copied names with the change.

| Workload | Definitions | Median elapsed ms, baseline / candidate | Median peak RSS KiB, baseline / candidate |
| --- | ---: | ---: | ---: |
| Argumentless aliases | 128 | 5.33 / 5.63 | 9,072 / 11,296 |
| `Data.Nat.Base` | 77 | 19.39 / 19.44 | 20,624 / 21,584 |
| `Function.Bundles` | 1,021 | 35.15 / 35.11 | 27,552 / 28,544 |
