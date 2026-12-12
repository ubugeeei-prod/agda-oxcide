# Applied constructor projections

The evaluator can select an existing argument or constructor field directly
when a checked function splits on a constructor and its selected body returns
a variable. These trials used the release profile of OxCaml 5.4.0+ox on an
Apple M4 Max running macOS 26 arm64. The base was `4031c7c8`. The two
evaluation modes used the same patched binary. A separate unpatched executable
served as a control for whole-process timings.

## Time and allocation

| Workload | Reference | Projection | Faster projection rounds |
| --- | ---: | ---: | ---: |
| Evaluate one complete `pick` application | 51.63 ns | 39.50 ns | 18/18 |
| OCaml bytes per application | 320 B | 200 B | |
| Fresh CLI check of `Data.Nat.Properties` | 327.59 ms | 328.95 ms | 4/18 |

The two checked equations are `pick (left x _) = x` and `pick (right _ y) = y`.
Each batch alternated the constructors over the fields 17 and 42 and checked
the result of every call. Input terms and the checking session were reused.
One warmup call populated the plan before a full major collection and the
timed batch. Projection mode used the plan on all 750,000 measured calls.
Both variants include ordinary operand evaluation. The median paired time
change was −23.5%.

The CLI timings include process startup, imports, checking and output. Each
run accepted 2,099 definitions with identical stdout, empty stderr and exit
status zero. The unpatched reference median was 327.34 ms. Patched reference
times ranged from 322.48 to 333.33 ms and projection times from 323.49 to
345.43 ms. Median paired time increased by 0.91%. This workload gives no
whole-check speedup. The shared host ran two discarded rounds and eighteen
measured rounds with rotating order. [Individual timings](timings.csv)

## Work in fresh single-worker checks

| Standard library root | Definitions | Completed projections | Reference bytes | Projection bytes | Remaining steps in both modes |
| --- | ---: | ---: | ---: | ---: | ---: |
| `Data.Nat.Properties` | 2,099 | 1,086 | 659,082,832 | 659,000,520 | 99,476,680 |
| `Algebra.Bundles` | 2,148 | 32 | 136,428,136 | 136,431,496 | 99,905,587 |
| `Algebra.Lattice.Properties.BooleanAlgebra` | 1,868 | 563 | 399,988,976 | 399,863,400 | 99,677,607 |

A separate executable sampled OCaml allocated bytes at the CLI success
summary. Each value repeated in three fresh processes per mode. Hits count
completed reductions in the returned checker state. The largest timed root
saves 82,312 bytes, about 0.0125% of its total. Plan storage and misses also
carry costs, as the small increase for `Algebra.Bundles` shows.
[Counter samples](work.csv) · [Instrumentation patch](counters.patch)

## Reproduction

From the repository root with the pinned toolchain and fixture checkouts:

```sh
dune build --profile release .x/bench/bench.exe agda-oxcide/bin/agx.exe
_build/default/.x/bench/bench.exe jit-trial field-reference 750000
_build/default/.x/bench/bench.exe jit-trial field-projection 750000
src=.x/fixtures/git/standard_library/src
_build/default/agda-oxcide/bin/agx.exe check --jobs 1 --eval-mode reference --include "$src" "$src/Data/Nat/Properties.agda"
_build/default/agda-oxcide/bin/agx.exe check --jobs 1 --eval-mode projection --include "$src" "$src/Data/Nat/Properties.agda"
```

Time the uninstrumented CLI externally. Apply `counters.patch` in a separate
checkout and rebuild the CLI to collect hits, bytes and remaining fuel.
