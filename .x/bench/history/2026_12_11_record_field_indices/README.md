# Refining record field indices

Compare release builds of `80e3543` and that revision plus
[decision 0231](../../../decisions/0231_record_field_indices.md).
Both use OxCaml 5.4.0-ox9 and Dune 3.22.2 on an Apple M2 Max with macOS 26.6.2.

The corpus now accepts 520 of 2,919 files and 482 of 1,187 standard library
files. It retains every previous acceptance and completes every check.
New acceptances include `Data.Product.Properties`, its `WithK` module,
and `Relation.Binary.Morphism.Construct.Product`. `Data.List.Properties`
now reaches `Data.Sum.Properties` at line 64, the first diagnostic for
121 standard library roots.

Fresh-process Hyperfine 2.0.0 samples use a warm filesystem cache, three
warmups and 15 samples per lane in each order. Median instruction counts
differ by at most 0.07% and median peak RSS differences stay within 0.11 MiB.

| Module | Forward median ms | Reverse median ms |
| --- | ---: | ---: |
| `Data.Nat.Base` | 27.12 / 26.90 | 26.90 / 27.15 |
| `Function.Bundles` | 58.96 / 59.69 | 61.52 / 58.81 |
| `Algebra.Bundles` | 75.62 / 77.96 | 75.78 / 75.86 |

[All 180 samples](samples.csv)
