# Generalizable record variables

Compare release builds of `8899bea` and that revision with
[decision 0205](../../../decisions/0205_generalized_records.md).
Both use OxCaml 5.4.0-ox9 and Dune 3.22.2 on an Apple M2 Max with macOS 26.6.2.
The five fixtures use the revisions in the pinned manifest.

Run the corpus collector with `--jobs 8`. All formerly accepted files still
check, and both runs complete all 2,919 checks.

| Fixture | Baseline | With generalizable records | Total |
| --- | ---: | ---: | ---: |
| Agda standard library | 338 | 340 | 1,187 |
| Cubical | 1 | 1 | 1,091 |
| agda-categories | 34 | 35 | 502 |
| agda2hs | 0 | 0 | 103 |
| Agda primitive modules | 0 | 0 | 36 |

`Algebra.Construct.NaturalChoice.Base`, `Function.Properties.Equivalence`,
and `Categories.Functor.Restriction` are the new accepts. Before module
re-export support landed, the same five fixtures accepted 351 files. The
re-export change raised that to 373, and generalization raised it to 376.

Run `agx check --include SRC SRC/MODULE.agda` in fresh processes with Hyperfine
2.0.0, three warmups, and 15 samples per lane in each of two runs, in forward
and reverse order. The filesystem cache is warm. The paired medians below
show baseline and candidate wall time in ms. Median instruction counts
differ by less than 0.03% in each pair, and median peak RSS differs by at
most 0.04 MiB.

| Module | Forward | Reverse |
| --- | ---: | ---: |
| `Data.Nat.Base` | 27.37 / 26.78 | 27.40 / 27.60 |
| `Function.Bundles` | 63.00 / 62.30 | 63.38 / 63.28 |
| `Algebra.Bundles` | 78.40 / 77.27 | 78.63 / 78.54 |

[All 180 samples](samples.csv)
