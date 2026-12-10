# Returning a generalizable argument in a motive

Compare release builds of `e392f94` and that revision plus
[decision 0232](../../../decisions/0232_generalizable_argument_projection.md).
Both use OxCaml 5.4.0-ox9 and Dune 3.22.2 on an Apple M2 Max with macOS 26.6.2.

The corpus now accepts 521 of 2,919 files and 483 of 1,187 standard library
files. It retains previous acceptances and completes every check.
`Data.Sum.Properties` now checks. A module opening in a function telescope
at line 29 of `Function.Properties.RightInverse` is the first diagnostic
for 121 standard library roots.

Fresh-process Hyperfine 2.0.0 samples use a warm filesystem cache, three
warmups and 15 samples per lane in each order. Median instruction counts
differ by at most 0.03% and median peak RSS differences stay below 0.02 MiB.

| Module | Forward median ms | Reverse median ms |
| --- | ---: | ---: |
| `Data.Nat.Base` | 27.41 / 27.89 | 26.84 / 26.92 |
| `Function.Bundles` | 59.27 / 58.76 | 58.86 / 59.40 |
| `Algebra.Bundles` | 75.73 / 75.62 | 76.00 / 76.11 |

[All 180 samples](samples.csv)
