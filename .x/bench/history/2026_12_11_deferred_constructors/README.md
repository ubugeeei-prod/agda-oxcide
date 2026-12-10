# Deferred constructor resolution

Compare the release build of `d3812e8` with that revision plus
[decision 0211](../../../decisions/0211_deferred_constructor_resolution.md).
Both use OxCaml 5.4.0-ox9 and Dune 3.22.2 on an Apple M2 Max with macOS 26.6.2.

The pinned corpus with `--jobs 8` retains every previous acceptance. It adds
23 standard library modules and two agda-categories modules. All 2,919
checks finish in both runs. The standard library reaches 387 of 1,187 and
the full corpus 425 of 2,919. The new accepts include `Data.Fin.Base`
(58 definitions), `Data.List.Base`, and `Data.Maybe.Relation.Unary.Any`.

Fresh-process `agx check --include SRC SRC/MODULE.agda` samples use Hyperfine
2.0.0, a warm filesystem cache, three warmups, and 15 samples per lane in
forward and reverse order. Each pair shows baseline and candidate median
wall time in ms. All median instruction differences are below 0.1% and
all median peak RSS differences are below 0.17 MiB.

| Module | Forward | Reverse |
| --- | ---: | ---: |
| `Data.Nat.Base` | 26.83 / 27.44 | 27.51 / 26.71 |
| `Function.Bundles` | 64.56 / 62.88 | 63.41 / 63.33 |
| `Algebra.Bundles` | 77.10 / 78.10 | 77.89 / 77.05 |

[All 180 samples](samples.csv)

The source-scope follow-up retains all 2,919 acceptance and rejection
outcomes. Comparing it against `10bfdda` with the same timings shows median
instruction differences below 0.18% and peak RSS differences below
0.11 MiB. Median wall-time differences range from −1.4% to +1.6%.

[All 180 source-scope samples](source_scope_samples.csv)
