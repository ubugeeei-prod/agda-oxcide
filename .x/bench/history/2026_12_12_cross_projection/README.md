# Projection equations during index splitting

Compare the implementation at `bac19325` with the
[cross-projection change](../../../decisions/0758_cross_projection_indices.md)
in the Dune development profile on Darwin arm64 with OxCaml `5.4.0+ox`.
Time fresh `agx check` processes through exit, requiring status zero and
identical stdout. Alternate the order of each pair, discard two warm-up
pairs and measure ten pairs per workload. The first two runs overlapped
other builds. Repeat once after the local mutation run finished.

| Median wall time in ms | [First](first.csv) | [Repeat](repeat.csv) | [After mutation run](control.csv) |
| --- | ---: | ---: | ---: |
| Pair refinements | 21.185 → 22.175 | 18.630 → 17.360 | 12.705 → 12.740 |
| Data.Nat.Properties | 508.770 → 513.745 | 482.050 → 548.985 | 402.235 → 399.605 |

The standard library control slowed down in the first two runs, especially
the repeat. The third run did not reproduce that slowdown. Retain the
change for its corrected typing behavior. The measurements are noisy.

For the first workload, use `--safe --without-K` and import
`Agda.Builtin.Equality` and `Agda.Builtin.Nat`. Declare a record `Pair`
with constructor `pair` and fields `left right : Nat`. Open it and check
128 copies of this function numbered 1 through 128, for 132 definitions.

```agda
same1 : {p q : Pair} → right p ≡ right q → left p ≡ left q → p ≡ q
same1 refl refl = refl
```

The second workload checks 2,099 definitions with the pinned standard
library's `src` directory passed via `--include`. Cases comparing
different projections change verdict and are tested separately.
