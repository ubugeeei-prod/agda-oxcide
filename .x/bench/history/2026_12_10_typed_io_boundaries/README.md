# Typed import and LSP boundaries

Apple M5, macOS arm64, OxCaml 5.4.0-ox9, hyperfine 2.0.0. Both executables
use the repository's native `agx.exe` build with `-O3`. The baseline was
`160accd`. Each workload matched exit status, stdout, and stderr.

| Workload | Before, ms | After, ms | Instructions before → after |
| --- | ---: | ---: | ---: |
| Check pinned `Data/Nat/Base.agda` | 14.823 ± 0.947 | 14.226 ± 0.331 | 238.723 M → 238.755 M |
| LSP formatting | 5.891 ± 0.206 | 5.845 ± 0.148 | 123.248 M → 122.718 M |
| LSP synchronization | 11.969 ± 0.245 | 13.040 ± 0.266 | 273.154 M → 273.198 M |

The table reports means and sample standard deviations from sequential
hyperfine batches. Checking used four warmups and 24 samples per binary.
LSP used five warmups and 28 samples per binary. Formatting sends 2,000
requests against the same open two-line document. Synchronization sends 200
full-text updates to an open document with 32 independent universe
definitions, alternating its trailing whitespace. Both sessions shut down
and send an exit notification.

The sequential synchronization batches showed a wall-time difference. With a
balanced shuffled execution order across 72 fresh-process pairs, the median
after-minus-before wall time was +0.020 ms, with a 95% percentile bootstrap
interval from −0.062 to +0.100 ms. The same follow-up for formatting gave
−0.019 ms with an interval from −0.061 to +0.026 ms. These timings include
subprocess start and wait and are compared within each pair.

The preliminary `imports` batch predates scoping the loader to elaboration.
The `import` pairs compare the baseline against the first commit with the
scoped loader. The `imports_final` batch in the table uses the final
executable with both refactors.

[Hyperfine samples](samples.csv) · [Interleaved samples](pairs.csv)
