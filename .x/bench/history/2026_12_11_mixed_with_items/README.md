# Inline and ordinary with items

Compare the release build of `dfb3617` with that revision plus
[decision 0220](../../../decisions/0220_mixed_with_items.md).
Both use OxCaml 5.4.0-ox9 and Dune 3.22.2 on an Apple M2 Max with macOS 26.6.2.

All 2,919 corpus outcomes match, with 477 files accepted. The standard
library's `Data.List.Properties` now checks the mixed with-clause at
line 1200. Its next diagnostic is a let binding in a telescope at line
1337, which now accounts for 45 first diagnostics in the standard library.

Fresh-process Hyperfine 2.0.0 samples use a warm filesystem cache, three
warmups and 15 samples per lane in each order. Median instruction counts
differ by less than 0.04% on all three controls. Median peak RSS differences
stay within 0.10 MiB.

| Module | Forward median ms | Reverse median ms |
| --- | ---: | ---: |
| `Data.Nat.Base` | 26.92 / 26.62 | 26.63 / 27.23 |
| `Function.Bundles` | 61.18 / 58.91 | 59.23 / 59.12 |
| `Algebra.Bundles` | 77.15 / 77.11 | 77.33 / 77.09 |

[All 180 samples](samples.csv)
