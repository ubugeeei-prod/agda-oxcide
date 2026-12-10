# Constant result families for constructor arguments

Compare release builds of `591e425` and that revision plus
[decision 0257](../../../decisions/0257_solve_constant_result_families.md).
Both use OxCaml 5.4.0-ox9 and Dune 3.22.2 on an Apple M2 Max with macOS
26.6.2.

Both runs accept the same 600 of 2,919 files with zero incomplete.
`Data.Fin.Properties` now passes the result family of `uncurry`
at line 699 and first reports an unsolved family at line 1083.

Controls use three warmups and 15 fresh samples per lane and order.
Median instructions fall 0.2–0.3% for `Data.Nat.Base`, rise less
than 0.15% for `Algebra.Bundles`, and differ by less than 0.1% for
`Function.Bundles`. Median peak RSS falls by 16–96 KiB.

| Module | Forward median ms, baseline / candidate | Reverse median ms, baseline / candidate |
| --- | ---: | ---: |
| `Data.Nat.Base` | 26.88 / 26.10 | 26.87 / 26.22 |
| `Function.Bundles` | 59.57 / 59.17 | 59.42 / 58.34 |
| `Algebra.Bundles` | 80.33 / 78.66 | 80.77 / 78.32 |

[Standard library samples](stdlib_samples.csv).
