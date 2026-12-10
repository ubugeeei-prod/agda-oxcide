# Local evidence for erased instance arguments

Compare release builds of `428b2a9` and that revision plus
[decision 0225](../../../decisions/0225_erased_local_instance_evidence.md).
Both use OxCaml 5.4.0-ox9 and Dune 3.22.2 on an Apple M2 Max with macOS 26.6.2.

All 2,919 corpus outcomes match, with 477 files accepted and no incomplete
checks. `Data.Nat.Properties` resolves the instance at line 933. It next
reaches a hidden argument at line 983, the first diagnostic for 140
standard library roots.

Fresh-process Hyperfine 2.0.0 samples use a warm filesystem cache, three
warmups and 15 samples per lane in each order. Median instruction counts
differ by at most 0.03% and median peak RSS differences stay below 0.05 MiB.

| Module | Forward median ms | Reverse median ms |
| --- | ---: | ---: |
| `Data.Nat.Base` | 25.89 / 26.02 | 26.45 / 27.29 |
| `Function.Bundles` | 57.53 / 57.27 | 59.86 / 59.63 |
| `Algebra.Bundles` | 73.97 / 74.14 | 74.19 / 73.76 |

[All 180 samples](samples.csv)
