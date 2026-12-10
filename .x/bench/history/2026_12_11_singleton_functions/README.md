# Inferring functions into singleton records

Compare release builds of `6d068f4` and that revision plus
[decision 0238](../../../decisions/0238_infer_functions_into_singletons.md).
Both use OxCaml 5.4.0-ox9 and Dune 3.22.2 on an Apple M2 Max with macOS 26.6.2.

The pinned corpus accepts 548 of 2,919 files with zero incomplete checks.
The 18 additional acceptances are in the standard library, which reaches
508 of 1,187 files. They include `Data.Unit.Polymorphic.Properties`,
whose unit equivalence now infers both maps, `Algebra.Construct.Terminal`,
and `Effect.Monad.Reader`. Every prior acceptance is retained.

Fresh-process Hyperfine 2.0.0 controls use a warm filesystem cache, three
warmups, and 15 samples per lane in each order. Median instructions
increase by at most 0.07% and median peak RSS increases by 0.06–0.11 MiB.

| Module | Forward median ms, baseline / candidate | Reverse median ms, baseline / candidate |
| --- | ---: | ---: |
| `Data.Nat.Base` | 26.66 / 27.33 | 26.49 / 26.66 |
| `Function.Bundles` | 58.82 / 60.75 | 59.02 / 60.04 |
| `Algebra.Bundles` | 75.87 / 77.29 | 76.22 / 76.21 |

[All 180 samples](samples.csv)
