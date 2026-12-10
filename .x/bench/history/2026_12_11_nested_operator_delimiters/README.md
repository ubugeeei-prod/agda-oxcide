# Nested operator delimiters

Compare release builds of `bf8f15c` and that revision with
[decision 0207](../../../decisions/0207_nested_operator_delimiters.md).
Both use OxCaml 5.4.0-ox9 and Dune 3.22.2 on an Apple M2 Max with macOS 26.6.2.

The five-fixture corpus with `--jobs 8` keeps all 392 previous accepts and
adds four standard library modules, including
`Algebra.Lattice.Properties.BooleanAlgebra` with 1,868 definitions. The
standard library reaches 360 of 1,187 and the full corpus 396 of 2,919.
Every check finishes in both runs.

Run `agx check --include SRC SRC/MODULE.agda` with Hyperfine 2.0.0 in fresh
processes, using a warm filesystem cache. Each lane includes three warmups
and 15 samples in forward and reverse order. Each pair is the baseline and
candidate median wall time in ms. Median instruction counts differ by less
than 0.15% within each pair, and peak RSS medians differ by at most 0.22 MiB.

| Module | Forward | Reverse |
| --- | ---: | ---: |
| `Data.Nat.Base` | 27.40 / 26.79 | 26.78 / 27.29 |
| `Function.Bundles` | 63.27 / 62.50 | 62.19 / 63.42 |
| `Algebra.Bundles` | 77.62 / 77.09 | 77.34 / 76.72 |

[All 180 samples](samples.csv)
