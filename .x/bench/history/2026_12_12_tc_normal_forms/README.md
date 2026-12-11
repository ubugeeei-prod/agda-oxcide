# Reflecting TC normal forms

Compare the native checker at `3a3ffeb9` with
[TC normal-form quotation](../../../decisions/0593_reflect_tc_normal_forms.md).
Both builds use the pinned OxCaml toolchain on an Apple M5 with
macOS 26.6.2.

Each sample is a fresh `agx check` process including startup and file
loading. After three warmups, take 15 samples per executable in
alternating order. Peak RSS comes from `/usr/bin/time -l`.
Both executables return identical output for each workload.

The generated module checks 192 declarations. Each runs a
metaprogram that normalises the reflected application `2 + 3` and
hands the result to `unify`.

| Workload | Definitions | Median elapsed ms, baseline / candidate | Median peak RSS KiB, baseline / candidate |
| --- | ---: | ---: | ---: |
| TC normalisation | 193 | 9.23 / 9.04 | 17,616 / 17,664 |
| `Data.Nat.Base` | 77 | 20.06 / 19.91 | 21,648 / 21,648 |
| `Function.Bundles` | 1,021 | 36.45 / 36.33 | 29,088 / 29,056 |
