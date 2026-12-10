# Qualified operator sections

Compare release builds of `1a263b5` and that revision with
[decision 0208](../../../decisions/0208_qualified_operator_sections.md).
Both use OxCaml 5.4.0-ox9 and Dune 3.22.2 on an Apple M2 Max with macOS 26.6.2.

The corpus with `--jobs 8` keeps every previously accepted file and adds
three standard library modules, including `Data.Parity.Properties` with
1,496 definitions. The standard library reaches 363 of 1,187 and the full
corpus 399 of 2,919. Every check finishes in both runs.

Fresh-process `agx check --include SRC SRC/MODULE.agda` samples use Hyperfine
2.0.0, a warm filesystem cache, three warmups, and 15 samples per lane in
forward and reverse order. Each pair shows baseline and candidate median
wall time in ms. Median instruction counts differ by less than 0.08% within
each pair, and median peak RSS differs by at most 0.13 MiB.

| Module | Forward | Reverse |
| --- | ---: | ---: |
| `Data.Nat.Base` | 27.05 / 27.86 | 26.93 / 26.71 |
| `Function.Bundles` | 62.97 / 62.65 | 62.59 / 62.65 |
| `Algebra.Bundles` | 76.36 / 77.55 | 77.30 / 77.09 |

[All 180 samples](samples.csv)
