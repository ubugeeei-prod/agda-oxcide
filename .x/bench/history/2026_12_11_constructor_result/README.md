# Dependent constructor operands

Compare release builds of `48aeb032016c26517b998e0875aaac07d55904e7` and
that revision with [decision 0202](../../../decisions/0202_dependent_constructor_operands.md).
Both use OxCaml 5.4.0-ox9 and Dune 3.22.2 on an Apple M2 Max with 96 GiB RAM
and macOS 26.6.2. The standard library v2.4 fixture is pinned at
`2a5a0dec0a3cb5c87468ce101388a513d39dbf10`.

## Compatibility

Run the corpus collector on both binaries with `--fixture standard_library
--jobs 8`. Both accept 316 of 1,187 modules and complete all checks. The 275
modules first rejected at `cong suc` in `Data.Fin.Base:135` now reach the
overloaded `zero` inside the pair at `Data.Fin.Base:164`. Every other first
diagnostic is identical. A separate passing example exercises the new path,
and the same application with a conflicting expected result is rejected.

## Performance

Run `agx check --include SRC SRC/MODULE.agda` with Hyperfine 2.0.0 in fresh
processes and with a warm filesystem cache. Take three warmups and 15 samples
per lane in each of two runs, in forward and reverse order. Each pair reports
the baseline and candidate median wall time in ms. Instructions differed by
at most 0.11% within a pair, and peak RSS medians differed by at most 0.05 MiB.

| Module | Forward | Reverse |
| --- | ---: | ---: |
| `Data.Nat.Base` | 26.09 / 26.11 | 27.47 / 26.79 |
| `Function.Bundles` | 60.93 / 60.81 | 63.16 / 62.40 |
| `Algebra.Bundles` | 75.24 / 76.27 | 77.76 / 77.31 |

[All 180 samples](samples.csv)
