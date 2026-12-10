# Nested singleton records

Compare release builds of `da0fbce` and that revision plus
[decision 0235](../../../decisions/0235_eta_for_nested_singleton_records.md).
Both use OxCaml 5.4.0-ox9 and Dune 3.22.2 on an Apple M2 Max with macOS 26.6.2.

The pinned corpus retains identical outcomes for all 2,919 files, with
530 accepted and zero incomplete checks. The standard library's
`Data.Unit.Polymorphic.Properties` now checks the lifted unit equality on
line 41 and reaches a separate implicit argument on line 112.

Fresh-process Hyperfine 2.0.0 samples use a warm filesystem cache, three
warmups, and 15 samples per lane in each order. Instruction count medians
differ by at most 0.03% and peak RSS medians fall by 0.08–0.11 MiB.

| Module | Forward median ms, baseline / candidate | Reverse median ms, baseline / candidate |
| --- | ---: | ---: |
| `Data.Nat.Base` | 26.58 / 26.64 | 26.49 / 26.56 |
| `Function.Bundles` | 58.85 / 58.69 | 60.11 / 59.09 |
| `Algebra.Bundles` | 76.47 / 75.72 | 75.90 / 76.83 |

[All 180 samples](samples.csv)
