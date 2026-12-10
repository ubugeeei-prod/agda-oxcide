# Generalized datatype indices

Compare the release build of `907f538` with that revision plus
[decision 0212](../../../decisions/0212_generalized_datatype_indices.md).
Both use OxCaml 5.4.0-ox9 and Dune 3.22.2 on an Apple M2 Max with macOS 26.6.2.

The full corpus with `--jobs 8` keeps all previous acceptances and adds
three standard library modules, including `Relation.Binary.HeterogeneousEquality.Core`.
The standard library reaches 390 of 1,187 and the entire corpus 428 of
2,919, with every check finishing. `Data.Vec.Base` advances from a free
variable in the index domain at line 42 to the termination check for
`diagonal` at line 183.

Fresh-process `agx check --include SRC SRC/MODULE.agda` samples use Hyperfine
2.0.0, a warm filesystem cache, three warmups, and 15 samples per lane in
forward and reverse order. Each pair shows baseline and candidate median
wall time in ms. Median instruction differences are below 0.07% and
median peak RSS differences are at most 0.22 MiB.

| Module | Forward | Reverse |
| --- | ---: | ---: |
| `Data.Nat.Base` | 27.00 / 26.80 | 27.13 / 26.99 |
| `Function.Bundles` | 62.52 / 62.20 | 62.62 / 62.06 |
| `Algebra.Bundles` | 77.72 / 79.23 | 77.53 / 77.79 |

[All 180 samples](samples.csv)
