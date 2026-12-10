# Linear constructor indices in matches without K

Compare release builds of `2a3f5f8` and that revision with
[decision 0210](../../../decisions/0210_linear_constructor_indices.md).
Both use OxCaml 5.4.0-ox9 and Dune 3.22.2 on an Apple M2 Max with macOS 26.6.2.

The corpus with `--jobs 8` retains every previous acceptance and adds
`Relation.Binary.Construct.Closure.Reflexive` with 11 definitions. The
standard library reaches 364 of 1,187 and the full corpus 400 of 2,919.
All checks finish in both runs. `Data.Nat.Properties` advances from the
successor injectivity match at line 289 to an unsolved implicit argument
at line 654.

Fresh-process `agx check --include SRC SRC/MODULE.agda` samples use Hyperfine
2.0.0, a warm filesystem cache, three warmups, and 15 samples per lane in
forward and reverse order. Each pair shows baseline and candidate median
wall time in ms. All median instruction differences are below 0.1% and
all median peak RSS differences are below 0.07 MiB.

| Module | Forward | Reverse |
| --- | ---: | ---: |
| `Data.Nat.Base` | 27.09 / 27.08 | 26.58 / 26.81 |
| `Function.Bundles` | 61.72 / 62.27 | 62.47 / 62.36 |
| `Algebra.Bundles` | 77.39 / 77.38 | 77.62 / 77.67 |

[All 180 samples](samples.csv)
