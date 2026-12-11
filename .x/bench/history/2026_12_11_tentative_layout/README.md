# Tentative layout columns

[Decision 0299](../../../decisions/0299_tentative_layout_columns.md)
allows a layout block after a same-line keyword to start inside the
enclosing confirmed indentation. Agda 2.8.0 and agx both check the
standalone private-module example, with bodies on both sides of the
tentative column.

Six standard-library modules change from rejected to accepted. All 43
definitions of `Data.Product.Function.Dependent.Propositional` now check.
The standard library accepts 666 of 1,187 modules. The full corpus
accepts 767 of 2,919 modules with zero incomplete results.

Release builds use OxCaml 5.4.0-ox9 and Dune 3.22.2 on an Apple M2 Max
with macOS 26.6.2. The baseline is `550f0e1`. Each order uses three
warmups and fifteen measured processes per lane. Median instructions
increase by 0.04–0.16% on the three controls.

| Module | Forward median ms, baseline / candidate | Reverse median ms, baseline / candidate |
| --- | ---: | ---: |
| `Data.Nat.Base` | 25.61 / 25.54 | 26.94 / 26.34 |
| `Function.Bundles` | 57.50 / 56.83 | 59.31 / 59.57 |
| `Algebra.Bundles` | 76.80 / 79.06 | 79.13 / 80.96 |

[Standard-library samples](stdlib_samples.csv)
