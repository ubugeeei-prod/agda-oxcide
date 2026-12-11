# Tune GC for native Agda checking

The confirmation uses release binaries from `1f59795` and the same
checkout with a variable-body closure fast path. The machine is an Apple
M5 running macOS 26.6.2 arm64. The builds use the repository's OxCaml
`5.4.0+ox` switch and Dune 3.22.2. Hyperfine 2.0.0 runs the binaries
directly with a warm filesystem cache.

The standard library is pinned to `2a5a0dec0a3cb5c87468ce101388a513d39dbf10`.
The startup-sized control checks `identity.agda`. The heavy inputs are
`Algebra/Bundles.agda` and `Data/Nat/Properties.agda`. The three-root case
checks `Data/Nat/Properties.agda`, `Function/Bundles.agda`, and
`Algebra/Bundles.agda` in that order. It runs with one and three jobs.
Before timing, both binaries with both GC settings produced identical exit
status, stdout, and stderr for every workload and the `wrong_type.agda`
rejection fixture.

The survey at `71652f6` found that the heavy single-root check spent about
226 ms of CPU time in 229 ms of wall time. During a separate four-second
sample of repeated checks, `do_some_marking` was the most frequent leaf
with 663 of 3,363 main-thread samples. `Eval.eval` was the top application
leaf with 454 samples. The short-application and unboxed-level-view trials
showed no consistent latency reduction on the three-root case.

The initial GC sweep compared several minor heap sizes. The next sweep
varied the major heap space overhead with the minor heap held at 512k
words. A follow-up compared both settings independently. The `o=320`
setting improved the serial three-root case with the default minor heap
and used less resident memory than the default configuration in that
trial. The runtime flag sets the major collector's `space_overhead`.
[OCaml runtime parameters](https://ocaml.org/manual/5.4/runtime.html)

## Confirmed results

The four configurations ran in forward order and then in reverse order.
Each block used two warmups and nine recorded runs. Statistics pool all
18 runs per cell. The identity case is sensitive to startup noise.
Instruction counters cover the measured process on macOS. Peak RSS
measures a different property from total heap allocation.

| Workload | Configuration | Wall mean ± σ (ms) | Wall median (ms) | Median instructions (M) | Median peak RSS (MiB) |
| --- | --- | ---: | ---: | ---: | ---: |
| Identity | Baseline | 2.14 ± 0.08 | 2.13 | 29.5 | 5.34 |
| | Closure | 2.12 ± 0.08 | 2.11 | 29.5 | 5.34 |
| | GC | 2.10 ± 0.03 | 2.10 | 29.5 | 5.34 |
| | Closure and GC | 2.09 ± 0.03 | 2.09 | 29.5 | 5.34 |
| Algebra | Baseline | 40.74 ± 1.66 | 40.02 | 679.6 | 29.73 |
| | Closure | 39.39 ± 0.59 | 39.22 | 676.7 | 29.72 |
| | GC | 35.15 ± 3.77 | 34.28 | 589.3 | 29.92 |
| | Closure and GC | 34.00 ± 0.44 | 33.90 | 589.8 | 30.03 |
| Nat properties | Baseline | 212.28 ± 5.93 | 211.23 | 3,638.9 | 89.12 |
| | Closure | 211.06 ± 4.52 | 209.15 | 3,644.3 | 89.03 |
| | GC | 178.37 ± 4.96 | 176.96 | 3,138.0 | 92.80 |
| | Closure and GC | 177.97 ± 4.37 | 176.49 | 3,148.7 | 92.98 |
| Three roots, one job | Baseline | 287.96 ± 6.89 | 286.76 | 4,822.6 | 114.05 |
| | Closure | 278.64 ± 5.42 | 276.41 | 4,810.8 | 96.58 |
| | GC | 234.06 ± 4.36 | 233.21 | 4,101.9 | 109.61 |
| | Closure and GC | 236.12 ± 7.45 | 234.24 | 4,111.1 | 109.92 |
| Three roots, three jobs | Baseline | 196.50 ± 4.92 | 195.60 | 4,732.1 | 110.29 |
| | Closure | 194.95 ± 4.51 | 194.13 | 4,731.3 | 110.30 |
| | GC | 161.59 ± 1.84 | 160.87 | 4,100.0 | 117.55 |
| | Closure and GC | 165.40 ± 13.19 | 162.49 | 4,116.6 | 117.46 |

For the serial three-root check, the closure change improved median wall
time by 3.6%. A 95% bootstrap interval obtained by resampling within each
run block was −4.9% to −1.8%. With the closure change and GC setting both
applied, median time improved by 18.3% for one job and 16.9% for three jobs.
The corresponding intervals were −19.7% to −16.9% and −18.6% to −15.8%.
Peak RSS for the combined variant fell by 3.6% in the serial check and rose
by 6.5% in the parallel check. Results for other machines and long-running
editor sessions may differ.

## Reproduce the runtime comparison

Build `agda-oxcide/bin/agx.exe` in the release profile. Run this from the
repository root with the pinned standard-library fixture available.

```sh
stdlib=.x/fixtures/git/standard_library/src
check="_build/default/agda-oxcide/bin/agx.exe check --jobs 1 --diagnostics compact --color never --include $stdlib $stdlib/Data/Nat/Properties.agda $stdlib/Function/Bundles.agda $stdlib/Algebra/Bundles.agda"
env -u OCAMLRUNPARAM -u CAMLRUNPARAM hyperfine --warmup 2 --runs 9 \
  --metrics time_wall_clock:ms,time_cpu:ms,instructions,memory_peak_resident:MiB \
  --env '' --env 'OCAMLRUNPARAM=o=320' --env 'OCAMLRUNPARAM=o=320' --env '' \
  -n default_first "$check" -n tuned_first "$check" \
  -n tuned_second "$check" -n default_second "$check"
```

Apply the setting to a single process with `OCAMLRUNPARAM=o=320 agx check ...`.

[Sweep samples](sweep_samples.csv) · [Confirmation samples](confirmation_samples.csv)
