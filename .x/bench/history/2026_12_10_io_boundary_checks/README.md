# Compile-time I/O boundaries

The baseline is `64d2161`, built with the pinned OxCaml 5.4.0-ox9 on macOS
arm64. Proof search uses 1,500 definitions of the form `U0 : Set₁` and
`U0 = Set`, followed by one identity goal. The import and LSP
synchronization workloads are defined in the [typed boundary comparison](../2026_12_10_typed_io_boundaries/README.md).
Every workload matched exit status, stdout, and stderr.

| Workload | Before median, ms | After median, ms | Paired median and 95% interval, ms |
| --- | ---: | ---: | --- |
| Import-heavy check | 14.813 | 14.796 | −0.087 [−0.155, +0.017] |
| Proof search | 5.731 | 5.690 | −0.039 [−0.074, +0.004] |
| LSP synchronization | 12.508 | 12.471 | −0.075 [−0.149, −0.005] |

Measurements are fresh-process wall time in balanced shuffled pairs. The
final run used five warmups and 80 pairs per workload. The interval is a
percentile bootstrap of the paired differences. An earlier driver that
passed both local callbacks around the recursive loop is retained as
`recursive_args` in the [raw samples](pairs.csv). The final `scoped_loop`
driver keeps one scoped loop and handles the single-reply case directly.
