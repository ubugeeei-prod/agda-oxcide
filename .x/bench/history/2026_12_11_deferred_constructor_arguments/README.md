# Deferring applications of overloaded constructors

Compare release builds of `f4a292f` and that revision plus
[decision 0242](../../../decisions/0242_defer_constructor_arguments.md).
Both use OxCaml 5.4.0-ox9 and Dune 3.22.2 on an Apple M2 Max with macOS 26.6.2.

The pinned corpus accepts 567 of 2,919 files with zero incomplete checks.
Nine additional standard library modules pass, including
`Data.Maybe.Properties`, and agda-categories now accepts
`Categories.Category.Restriction.Instance.PartialFunctions`. Every prior
acceptance is retained. Standard library and agda-categories counts are
526 of 1,187 and 40 of 502 respectively.

Fresh-process Hyperfine 2.0.0 controls use three warmups and 15 samples
per lane in each order. Instruction count medians differ by at most
0.09% and median peak RSS increases by at most 0.08 MiB.

| Module | Forward median ms, baseline / candidate | Reverse median ms, baseline / candidate |
| --- | ---: | ---: |
| `Data.Nat.Base` | 26.69 / 26.58 | 25.66 / 26.17 |
| `Function.Bundles` | 57.41 / 57.40 | 57.68 / 59.83 |
| `Algebra.Bundles` | 74.50 / 74.14 | 74.21 / 74.09 |

[All 180 samples](samples.csv)
