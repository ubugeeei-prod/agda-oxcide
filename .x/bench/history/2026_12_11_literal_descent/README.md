# Termination checking with large natural indices

[Decision 0275](../../../decisions/0275_compare_natural_indices_in_constant_work.md)
compares compact natural indices by magnitude. The colocated
1,000,000,000 case checks with Agda 2.8.0 and agx.
All 2,919 pinned corpus outcomes are unchanged, with 621 accepted and
zero incomplete results.

Each benchmark module has five declarations. It defines a datatype with
constructors at zero and a positive index, calls the same function at
zero from the positive clause, and checks the result by reflexivity.
Both agx builds check the same source for each index.

Release builds use OxCaml 5.4.0-ox9 and Dune 3.22.2 on an Apple M2 Max
with macOS 26.6.2. The baseline is `de2b21b`. Each order uses two warmups
and seven measured processes per lane.

| Index | Forward median ms, baseline / candidate | Reverse median ms, baseline / candidate | Median peak RSS MiB, baseline / candidate |
| ---: | ---: | ---: | ---: |
| 1,000 | 5.20 / 5.16 | 5.18 / 5.08 | 6.25 / 5.94 |
| 1,000,000 | 81.09 / 4.97 | 85.28 / 5.15 | 139.36 / 5.94 |
| 4,000,000 | 575.66 / 5.09 | 578.79 / 4.92 | 514.53 / 5.94 |

At index 4,000,000 the complete check is 113–118× faster.
Median instructions fall from 7.94 billion to 31.9 million. Candidate
instructions stay near 31.9 million across all three indices.

[Index workload samples](index_samples.csv)

The standard-library controls use three warmups and fifteen measured
processes per lane. Median instructions differ by less than 0.2%, and
median peak RSS differs by at most 16 KiB.

| Module | Forward median ms, baseline / candidate | Reverse median ms, baseline / candidate |
| --- | ---: | ---: |
| `Data.Nat.Base` | 26.63 / 26.56 | 26.13 / 26.20 |
| `Function.Bundles` | 59.63 / 59.84 | 59.72 / 58.44 |
| `Algebra.Bundles` | 79.87 / 80.32 | 79.45 / 79.78 |

[Standard-library samples](stdlib_samples.csv)
