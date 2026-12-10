# Reusing the parsed trees of imports

Record 0191 asks how much is saved by reusing parsed dependencies before
anything larger is built. This experiment kept, for each worker, the tree of
every import by path and gave it back while the bytes at that path were
unchanged. It was measured and not merged.

Apple Silicon, macOS 26.6.2, pinned OxCaml 5.4.0-ox9, both executables built
with `--profile release`. The baseline is `bcfba2e`. The runs were made inside
a process sandbox, where every case takes about twice as long as in the
[bottleneck survey](../2026_12_10_bottleneck_survey/README.md); only the two
columns of one row are compared. Each case ran five warmup pairs and then 41
pairs of direct process launches from Python, alternating which executable
ran first, with output discarded. Both executables printed the same bytes for
every case at every worker count.

The inputs are the survey's shared-import batch: `Shared00` to `Shared07`,
each with `open import Data.Nat.Base using (ℕ)`, `id : ℕ → ℕ`, and `id n = n`,
checked with the pinned standard library on the include path.

| Workload | Before, median ms | After, median ms | Change |
| --- | ---: | ---: | ---: |
| One root | 27.47 | 28.58 | +4.1% |
| Eight roots, one worker | 178.36 | 167.53 | −6.1% |
| Eight roots, two workers | 90.67 | 84.72 | −6.6% |
| Eight roots, four workers | 52.65 | 51.01 | −3.1% |
| Eight roots, eight workers | 34.58 | 37.63 | +8.8% |

Scanning and parsing the 33 imports of `Data.Nat.Base` is about 6% of a
serial batch. Where a worker checks one root, nothing is reused and the trees
that are kept make the major collector mark more: the single root and the
eight-worker batch became slower. The rest of the 6.5 times that eight roots
cost over one is elaboration and type checking of the same imports.

[Paired samples](samples.csv)
