# Retaining operands for TC quotation

Compare the native checker at `7499fc29` with
[unreduced operand capture](../../../decisions/0606_quote_tc_operand_syntax.md).
Both builds use the pinned OxCaml toolchain on an Apple M5 with
macOS 26.6.2.

Each sample is a fresh `agx check` process including startup and file
loading. After three warmups, take 15 samples per executable in
alternating order. Peak RSS comes from `/usr/bin/time -l`.
Both executables return identical output for each workload.

The generated module checks 256 declarations. Each metaprogram quotes
the application `suc zero + 3` and passes it straight to `unify`.

| Workload | Definitions | Median elapsed ms, baseline / candidate | Median peak RSS KiB, baseline / candidate |
| --- | ---: | ---: | ---: |
| Unreduced TC quotation | 257 | 9.84 / 10.44 | 17,968 / 18,288 |
| `Data.Nat.Base` | 77 | 20.50 / 20.55 | 21,936 / 21,952 |
| `Function.Bundles` | 1,021 | 37.12 / 37.03 | 29,200 / 29,232 |
