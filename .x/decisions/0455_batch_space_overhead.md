# Widen the major heap for one-shot checks

[Decision 0325](0325_tune_native_checking.md) kept the runtime's default major-heap `space_overhead` and
documented `OCAMLRUNPARAM=o=320` as a per-process setting for batch checks.
This decision supersedes its batch-check part. The default for general use,
and for the language server in particular, is unchanged.

A one-shot command that checks modules now sets `space_overhead` to 320
at startup: `check`, `prove`, `run`, `build`, and the `hir` and `clif` dumps.
These processes allocate heavily while elaborating and exit when they finish,
so a larger major heap trades a bounded amount of peak memory for less
marking and sweeping. The language server keeps the default because it runs
for a whole editor session, where retained memory matters more than
throughput. Formatting, linting, and the lossless dump do not elaborate and
also keep the default.

The executable root sets the parameter, because `agx.ml` owns the runtime
and the process environment. `Cli.batch_space_overhead` decides from the
arguments and the runtime's parameter string, which the root reads from
`OCAMLRUNPARAM`, or from `CAMLRUNPARAM` when that is unset, as the runtime
does. When that string already chooses `o`, the process keeps the user's
value. Library code never changes GC settings.

The pinned runtime's default `space_overhead` is 80. Release builds measured
80, 120, 160, 200, and 320 on `Data/Nat/Properties`, the three-module batch,
`Algebra/Lattice/Properties/BooleanAlgebra`, and agda-categories
`Categories/2-Category`, each with `--jobs 1` and `--jobs 4`, and then 240
and 280 between the two upper points. Instructions mostly fell as the
setting grew. Peak RSS grew by at most 6.4% on the single-module workloads at
every setting, but the serial three-module batch stayed 11 to 20 MiB above its
default from 120 through 280. At 320 every workload stayed within about 10%
of its default peak RSS: 10.1% for the serial batch, 9.4% for the parallel
batch, and at most 6.4% elsewhere. It also retired 13.7% to 15.0% fewer
instructions on the standard-library workloads and 7.1% fewer on
agda-categories. That makes 320 the knee, and the same value 0325 measured.

The setting trades memory for time on a single machine's measurements, and
other hosts and inputs may place the knee elsewhere. A user can still pass
any value through `OCAMLRUNPARAM`.

Every setting produced the same stdout, diagnostics, and exit status as the
default on every workload.

[Measurements](../bench/history/2026_12_11_batch_space_overhead/README.md)

[Decision 0506](0506_large_heap_space_overhead.md) lowers the setting to 160
once the major heap of a one-shot check exceeds 8 Mi words.
