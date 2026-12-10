# Sharing record field environments

Compare release builds of `ac97dbb` and that revision plus
[decision 0237](../../../decisions/0237_share_record_field_environments.md).
Both use OxCaml 5.4.0-ox9 and Dune 3.22.2 on an Apple M2 Max with macOS 26.6.2.

The [wide record workload](../2026_12_11_indexed_record_assignments/README.md)
runs fresh `agx check` processes, with two warmups and seven samples per
lane and order using Hyperfine 2.0.0. Both builds check the assignments
and projection proofs, and HIR at 128 fields is identical. Corpus outcomes
match on all 2,919 files, with 530 accepted and zero incomplete.

At 4,096 fields, median instruction counts fall from 1.665 billion to
865 million and peak RSS rises from 23.81–23.83 to 23.98 MiB. At 2,048 fields,
peak RSS falls from 18.42 to 14.55–14.58 MiB.

| Fields | Forward median ms, baseline / sharing | Reverse median ms, baseline / sharing |
| ---: | ---: | ---: |
| 8 | 5.09 / 4.87 | 4.96 / 4.82 |
| 32 | 4.94 / 4.88 | 4.94 / 4.92 |
| 128 | 5.39 / 5.23 | 5.23 / 5.21 |
| 512 | 8.76 / 6.94 | 8.75 / 6.78 |
| 1,024 | 17.89 / 10.65 | 17.18 / 10.34 |
| 2,048 | 63.00 / 40.10 | 63.92 / 41.32 |
| 4,096 | 222.81 / 119.43 | 223.94 / 120.26 |

Standard library controls use three warmups and 15 fresh samples per lane
in each order. Median instructions differ by at most 0.06% and median peak
RSS falls by 0.06–0.08 MiB.

| Module | Forward median ms, baseline / sharing | Reverse median ms, baseline / sharing |
| --- | ---: | ---: |
| `Data.Nat.Base` | 27.06 / 26.99 | 26.68 / 27.40 |
| `Function.Bundles` | 58.99 / 59.74 | 59.22 / 60.00 |
| `Algebra.Bundles` | 76.40 / 77.06 | 76.77 / 76.95 |

[Wide record samples](wide_samples.csv) and [standard library samples](stdlib_samples.csv).
