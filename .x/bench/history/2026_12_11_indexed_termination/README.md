# Termination of recursive calls that decrease a hidden index

Compare the release build of `c99ed6c` with the implementation in
[decision 0217](../../../decisions/0217_indexed_termination_shapes.md).
Both use OxCaml 5.4.0-ox9 and Dune 3.22.2 on an Apple M2 Max with macOS 26.6.2.

The full corpus with `--jobs 8` retains every previous acceptance.
The standard library gains 18 modules and reaches 408 of 1,187. The
full corpus reaches 446 of 2,919, with no incomplete results. New passes
include `Data.Vec.Base` with 84 definitions, `Data.Vec.Functional`,
and `Algebra.Properties.Semiring.Primality`.

Fresh-process `agx check --include SRC SRC/MODULE.agda` samples use Hyperfine
2.0.0, three warmups, and 15 samples per lane in forward and reverse order.
Each pair gives baseline and candidate median wall time in ms. Median
retired instructions differ by less than 0.07% within each pair. Median
peak RSS differs by at most 0.07 MiB.

| Module | Forward | Reverse |
| --- | ---: | ---: |
| `Data.Nat.Base` | 27.45 / 26.82 | 26.58 / 27.42 |
| `Function.Bundles` | 58.99 / 59.80 | 59.36 / 58.99 |
| `Algebra.Bundles` | 77.75 / 76.65 | 77.49 / 77.10 |

[All 180 samples](samples.csv)
