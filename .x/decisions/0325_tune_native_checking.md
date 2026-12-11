# Tune the native checker with hyperfine

The standard-library survey put GC and evaluation at the top of the
CPU samples. The short-application and unboxed-level-view trials showed
no consistent wall-time improvement on the three-root run. The
variable-body closure path reduced its serial median from 286.76 ms to
276.41 ms without changing the observed CLI results.

Instantiate `Var 0` directly with the argument and resolve older
variables in the existing closure environment. This avoids constructing
an environment list cell for those bodies. Keep the depth charge and
the normal evaluator path for every other body. The existing evaluator
cases exercise identity, capture of an outer variable, and the quotation
depth limit.

For batch checks, document `OCAMLRUNPARAM=o=320` as a per-process setting.
[Decision 0455](0455_batch_space_overhead.md) supersedes this part: one-shot
checking commands now set that value themselves.
With the closure change, it measured 234.24 ms for the serial three-root
run and 162.49 ms for the parallel run. Parallel peak RSS was 117.46 MiB
with the setting and 110.30 MiB with the default. Keep the runtime
default for general use, including long-running editor sessions.

`./x check` passed 1,160 native tests and 110 Agda specifications.

[Measurements and reproduction](../bench/history/2026_12_11_native_gc_tuning/README.md)
