# Recording the erasure of module copies

Compare native builds of `e6738a13` with and without the
[erasure fix](../../../decisions/0553_erasure_of_module_copies.md).
Both use the pinned OxCaml toolchain on an Apple M5 with macOS 26.6.2.
Each sample is a fresh `agx check` process including startup and file
loading. After three warmups, take 15 samples per executable in
alternating order. Peak RSS comes from `/usr/bin/time -l`.

Both executables check the same number of definitions in each file.
The generated source applies a parameterized module with one erased
and one ordinary definition to 768 different natural numbers and
refers to the ordinary member through each applied module.

| Workload | Definitions | Median elapsed ms, baseline / candidate | Median peak RSS KiB, baseline / candidate |
| --- | ---: | ---: | ---: |
| Module applications under `--erasure` | 2,306 | 8.41 / 8.66 | 17,760 / 17,744 |
| `Data.Nat.Base` | 77 | 20.48 / 20.58 | 20,672 / 20,656 |
| `Function.Bundles` | 1,021 | 35.11 / 35.36 | 26,880 / 26,848 |
