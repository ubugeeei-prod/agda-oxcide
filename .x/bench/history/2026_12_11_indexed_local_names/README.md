# Indexing names in deep contexts

Compare release builds of `be58fa2` and that revision plus
[decision 0239](../../../decisions/0239_index_deep_context_names.md).
Both use OxCaml 5.4.0-ox9 and Dune 3.22.2 on an Apple M2 Max with macOS 26.6.2.

The [wide record workload](../2026_12_11_indexed_record_assignments/README.md)
checks projections at both ends of the record. Hyperfine 2.0.0 runs native
`agx check` with two warmups and seven fresh processes per lane and
order. Both builds accept the inputs and HIR at 128 fields is identical.
Corpus outcomes match on all 2,919 files, with 548 accepted and zero
incomplete checks.

| Fields | Forward median ms, baseline / indexed | Reverse median ms, baseline / indexed |
| ---: | ---: | ---: |
| 8 | 5.02 / 5.72 | 5.02 / 4.98 |
| 32 | 5.78 / 5.46 | 4.95 / 5.00 |
| 128 | 5.80 / 5.46 | 5.26 / 5.17 |
| 512 | 7.26 / 6.72 | 6.64 / 6.29 |
| 1,024 | 10.43 / 8.09 | 10.05 / 7.94 |
| 2,048 | 42.37 / 13.57 | 40.21 / 12.55 |
| 4,096 | 120.55 / 25.77 | 120.70 / 25.21 |

The index raises median peak RSS by 2.5 MiB at 4,096 fields and reduces
the median instruction count from 865 million to 259 million. Against the
build before both earlier record optimizations, `5d6ee14`, the same
4,096-field source drops from 384.06 / 384.39 ms to 24.30 / 24.71 ms in the
two orders, a 15.6–15.8× speedup. It takes about 259 million instructions
instead of 3.984 billion, with median peak RSS around 26.5 MiB in both builds.
The cumulative comparison also includes decision 0238's compatibility
change, which did not change this source's acceptance.

Standard library controls use three warmups and 15 fresh samples per lane
in each order. Instruction count medians increase by at most 0.21% and
median peak RSS differs by at most 0.04 MiB.

| Module | Forward median ms, baseline / indexed | Reverse median ms, baseline / indexed |
| --- | ---: | ---: |
| `Data.Nat.Base` | 27.40 / 26.59 | 26.71 / 27.20 |
| `Function.Bundles` | 60.25 / 59.48 | 59.24 / 58.30 |
| `Algebra.Bundles` | 76.64 / 76.52 | 76.26 / 76.44 |

[Direct wide record samples](wide_samples.csv), [cumulative samples](cumulative_samples.csv),
and [standard library samples](stdlib_samples.csv).
