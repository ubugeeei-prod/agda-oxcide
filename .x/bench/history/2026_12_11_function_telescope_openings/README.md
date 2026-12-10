# Openings in dependent function types

Compare release builds of `4336526` and that revision plus
[decision 0233](../../../decisions/0233_function_telescope_openings.md).
Both use OxCaml 5.4.0-ox9 and Dune 3.22.2 on an Apple M2 Max with macOS 26.6.2.

The corpus now accepts 524 of 2,919 files and 486 of 1,187 standard library
files. It retains all previous acceptances and completes every check.
Three ring solver modules are newly accepted. The opening at line 29 of
`Function.Properties.RightInverse` parses, and a module supplied as record
fields at line 33 becomes the first diagnostic for 120 standard library roots.

Fresh-process Hyperfine 2.0.0 samples use a warm filesystem cache, three
warmups and 15 samples per lane in each order. Median instruction counts
increase by 0.06–0.14% and median peak RSS differences stay below 0.05 MiB.

| Module | Forward median ms | Reverse median ms |
| --- | ---: | ---: |
| `Data.Nat.Base` | 25.78 / 26.67 | 27.21 / 26.48 |
| `Function.Bundles` | 57.28 / 57.30 | 58.67 / 58.75 |
| `Algebra.Bundles` | 73.85 / 73.77 | 75.56 / 75.63 |

[All 180 samples](samples.csv)
