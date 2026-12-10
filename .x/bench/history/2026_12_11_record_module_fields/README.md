# Record fields supplied by modules

Compare release builds of `1a50167` and that revision plus
[decision 0234](../../../decisions/0234_record_fields_from_modules.md).
Both use OxCaml 5.4.0-ox9 and Dune 3.22.2 on an Apple M2 Max with macOS 26.6.2.

The corpus now accepts 530 of 2,919 files. Four additional standard library
modules and two additional agda-categories modules check. It retains all
previous acceptances and completes every check. `Function.Properties.RightInverse`
passes its module assignment on line 33 and reaches an implicit argument
on line 34, the first diagnostic for 123 standard library roots.

Fresh-process Hyperfine 2.0.0 samples use a warm filesystem cache, three
warmups and 15 samples per lane in each order. Median instruction counts
increase by 0.01–0.07% and median peak RSS increases by 0.02–0.05 MiB.

| Module | Forward median ms | Reverse median ms |
| --- | ---: | ---: |
| `Data.Nat.Base` | 26.94 / 26.78 | 26.44 / 26.46 |
| `Function.Bundles` | 59.04 / 59.00 | 59.58 / 59.60 |
| `Algebra.Bundles` | 76.27 / 75.71 | 76.09 / 76.33 |

[All 180 samples](samples.csv)
