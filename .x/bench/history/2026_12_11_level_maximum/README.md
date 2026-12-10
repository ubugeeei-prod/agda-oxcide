# Universe level maxima

Compare the release build of `9523adf` with that revision plus
[decision 0215](../../../decisions/0215_level_maximum_tail_sharing.md).
Both use OxCaml 5.4.0-ox9 and Dune 3.22.2 on an Apple M2 Max with macOS 26.6.2.

All 2,919 pinned corpus outcomes match, with 428 files accepted. The
64-type generated case produces identical HIR. Generate the input with
the [generalization ordering workload](../2026_12_11_generalization_dependency_order/README.md).

Fresh-process Hyperfine 2.0.0 timings use two warmups and nine samples per
lane in forward and reverse order. Each pair shows baseline and candidate
median wall time in ms.

| Types | Forward | Reverse |
| ---: | ---: | ---: |
| 8 | 4.61 / 4.65 | 4.57 / 4.53 |
| 64 | 8.94 / 6.96 | 8.43 / 6.64 |
| 256 | 165.42 / 66.88 | 165.47 / 67.26 |
| 512 | 1,253.37 / 450.05 | 1,253.53 / 449.05 |

At 512 types, median CPU time falls from 1.25 seconds to 0.45 seconds.
Retired instructions fall from 14.20 billion to 3.72 billion and peak RSS
from 16.92 to 16.84 MiB. Compared with the earlier 4.83-second agx median
before both changes, the same source takes 10.7× less wall time.

[All 144 scaling samples](scaling_samples.csv)

The accepted standard library controls use three warmups and 15 samples
in each order. Median retired instructions fall by 1.54–1.56% on
`Data.Nat.Base`, 5.36–5.39% on `Function.Bundles`, and 1.16–1.17% on
`Algebra.Bundles`. Median wall time decreases in both orders for all
three controls.

[All 180 standard library samples](stdlib_samples.csv)

## Agda 2.8.0 comparison

Both checkers accept the same 512-type source. The upstream command uses
`--no-libraries --ignore-interfaces` so it rechecks the file from source.
The agx build uses `agx check` and its embedded primitive module. Use the
same machine and a warm filesystem cache, with two warmups and seven
samples per lane in each order.

| Order | Agda wall | agx wall | Agda CPU | agx CPU | Agda peak RSS | agx peak RSS |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Agda first | 8.694 s | 0.450 s | 8.680 s | 0.449 s | 403.22 MiB | 16.84 MiB |
| agx first | 8.668 s | 0.449 s | 8.660 s | 0.448 s | 403.22 MiB | 16.84 MiB |

The agx median is 19.3× faster on this workload in both orders.
Retired instructions fall from about 92.97 billion to 3.72 billion.
This comparison covers a fresh check of one wide signature.

[All 28 upstream comparison samples](upstream_samples.csv)
