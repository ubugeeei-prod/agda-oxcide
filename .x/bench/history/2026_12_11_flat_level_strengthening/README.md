# Strengthening universe levels

Compare the release build of `1b2a533` with that revision plus
[decision 0219](../../../decisions/0219_flat_level_strengthening.md).
Both use OxCaml 5.4.0-ox9 and Dune 3.22.2 on an Apple M2 Max with macOS 26.6.2.

All 2,919 corpus outcomes match, with 477 files accepted. The generated
64-type signature produces identical HIR. Generate the inputs with the
[generalization ordering workload](../2026_12_11_generalization_dependency_order/README.md).

Fresh-process Hyperfine 2.0.0 timings use two warmups and nine samples per
lane in forward and reverse order. Each pair gives baseline and candidate
median wall time in ms.

| Types | Forward | Reverse |
| ---: | ---: | ---: |
| 8 | 4.86 / 4.69 | 4.89 / 4.86 |
| 64 | 6.90 / 5.87 | 6.85 / 5.95 |
| 256 | 66.88 / 19.67 | 66.94 / 19.47 |
| 512 | 449.63 / 59.28 | 449.76 / 59.42 |

At 512 types the median drops by 7.6× in both orders. Retired
instructions drop from 3.72 billion to 0.59 billion. At 64 types
median peak RSS falls from 11.08 to 7.92 MiB.

[All 144 scaling samples](scaling_samples.csv)

The three accepted standard library controls use three warmups and 15
samples per lane in each order. Instructions decrease by about 0.5%
and 0.4% on `Data.Nat.Base` and `Function.Bundles`. On
`Algebra.Bundles`, median peak RSS rises by 0.56–0.58 MiB with an
instruction difference below 0.07%.

[All 180 standard library samples](stdlib_samples.csv)

## Agda 2.8.0 comparison

Both checkers accept the same generated 512-type source. Run Agda with
`--no-libraries --ignore-interfaces` to check that file from source and
run agx with `agx check`. Each round uses one warmup and five samples
per checker with a warm filesystem cache.

| Order | Agda wall | agx wall | Agda CPU | agx CPU | Agda peak RSS | agx peak RSS |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Agda first | 8.667 s | 59.26 ms | 8.653 s | 58.07 ms | 403.23 MiB | 16.73 MiB |
| agx first | 8.780 s | 59.35 ms | 8.763 s | 58.16 ms | 403.22 MiB | 16.73 MiB |

On this fresh single-file workload, the agx median is 146–148× faster
and uses about 24× less peak RSS.

[All 20 upstream comparison samples](upstream_samples.csv)
