# Omitted parameters in constructor results

Compare release builds of `6de38df` and that revision with
[decision 0206](../../../decisions/0206_constructor_result_parameters.md).
Both use OxCaml 5.4.0-ox9 and Dune 3.22.2 on an Apple M2 Max with macOS 26.6.2.

Run `agx check` on the five pinned fixtures with the corpus collector and
`--jobs 8`. All 376 previously accepted files still check. The candidate
accepts 16 more standard library files, bringing that fixture to 356 of 1,187
and the full corpus to 392 of 2,919 accepted. Both runs complete all checks.
`Relation.Binary.Reasoning.Base.Double` now checks with 54 definitions.

Run `agx check --include SRC SRC/MODULE.agda` in fresh processes with Hyperfine
2.0.0. The filesystem cache is warm. Take three warmups and 15 samples per lane
in forward and reverse order. Each pair shows the baseline and candidate
median wall time in ms. Instruction count and peak RSS medians differ by less
than 0.05% and 0.04 MiB, respectively, within each pair.

| Module | Forward | Reverse |
| --- | ---: | ---: |
| `Data.Nat.Base` | 26.25 / 25.97 | 26.04 / 26.01 |
| `Function.Bundles` | 61.96 / 62.47 | 60.83 / 60.78 |
| `Algebra.Bundles` | 77.36 / 76.75 | 78.06 / 77.29 |

[All 180 samples](samples.csv)
