# Checked syntax through TC continuations

Compare the native checker at `32990126` with
[TC result syntax capture](../../../decisions/0646_retain_tc_result_syntax.md).
Both builds use the pinned OxCaml toolchain on an Apple M5 with macOS
26.6.2. After three warmups, each measurement is the median of 15 fresh
`agx check` processes per executable, run in alternating order. Peak RSS
comes from `/usr/bin/time -l`. Both executables returned identical stdout
on all three workloads.

The generated module checks 256 declarations. Each metaprogram unquotes
the reflected addition `1 + 3`, binds its result, quotes the binding, and
unifies the reflected term with its goal. The declaration proves the
value is four.

| Workload | Definitions | Median elapsed ms, baseline / candidate | Median peak RSS KiB, baseline / candidate |
| --- | ---: | ---: | ---: |
| TC operand round trip | 257 | 9.68 / 9.99 | 18,064 / 18,416 |
| `Data.Nat.Base` | 77 | 20.15 / 20.02 | 21,984 / 22,048 |
| `Function.Bundles` | 1,021 | 35.96 / 35.84 | 29,280 / 29,360 |
