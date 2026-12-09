# Checking the colocated specifications: agx and upstream Agda

Code and executable are recorded in the [environment](environment.json).
[Raw samples](samples.csv) retain every run: 11 per file for agx and 5 per file
for upstream Agda 2.8.0, over the 30 colocated specifications. No sample was
discarded and every sample exited 0, so both tools accept every file.

Each sample is one process: start, read the file, check it, exit. agx was a
native release build invoked as `agx check FILE`. Upstream was invoked as the
verifier invokes it, `agda --no-libraries --ignore-interfaces --safe
--without-K -i DIRECTORY FILE`.

| | agx | upstream Agda |
| --- | ---: | ---: |
| Sum of per-file median wall time | 167.0 ms | 2,911.1 ms |

Per file, the ratio of medians (upstream / agx) ranges from 12.5 to 30.6 with a
median of 16.2.

| File | agx median ms | agx min–max ms | upstream median ms | upstream min–max ms | ratio |
| --- | ---: | ---: | ---: | ---: | ---: |
| `.x/bench/bench.agda` | 6.38 | 5.79–438.48 | 122.8 | 112.0–127.8 | 19.3 |
| `.x/exec/exec.agda` | 5.23 | 5.09–6.87 | 84.0 | 81.9–87.5 | 16.1 |
| `.x/test_support/test_support.agda` | 5.16 | 5.08–5.88 | 83.0 | 74.0–83.7 | 16.1 |
| `.x/verify/verify.agda` | 4.87 | 4.70–5.79 | 78.2 | 76.1–80.0 | 16.1 |
| `.x/x.agda` | 5.21 | 5.02–6.00 | 78.4 | 76.9–83.6 | 15.0 |
| `agda-oxcide/bin/agx.agda` | 5.41 | 5.25–7.23 | 81.5 | 70.3–83.8 | 15.1 |
| `agda-oxcide/fmt/fmt.agda` | 5.32 | 5.03–6.16 | 81.4 | 80.5–90.0 | 15.3 |
| `agda-oxcide/lint/lint.agda` | 5.52 | 5.26–7.12 | 71.8 | 70.5–80.7 | 13.0 |
| `agda-oxcide/lsp/lsp.agda` | 5.43 | 5.08–7.00 | 68.7 | 67.9–83.0 | 12.7 |
| `agda-oxcide/prove/prove.agda` | 4.81 | 4.56–5.62 | 67.1 | 65.7–69.3 | 13.9 |
| `agda-oxcide/semantics/check/check.agda` | 5.06 | 4.67–5.60 | 68.5 | 62.4–71.1 | 13.5 |
| `agda-oxcide/semantics/core/core.agda` | 5.66 | 5.46–6.66 | 96.2 | 94.1–113.3 | 17.0 |
| `agda-oxcide/semantics/elab/elab.agda` | 5.06 | 4.86–5.70 | 95.9 | 95.4–110.3 | 19.0 |
| `agda-oxcide/semantics/library/library.agda` | 5.52 | 5.26–7.32 | 85.1 | 82.0–87.4 | 15.4 |
| `agda-oxcide/semantics/scope/scope.agda` | 5.39 | 5.09–6.31 | 97.1 | 91.4–99.0 | 18.0 |
| `agda-oxcide/syntax/lex/lex.agda` | 5.47 | 5.29–6.74 | 95.0 | 87.6–97.1 | 17.4 |
| `agda-oxcide/syntax/parse/parse.agda` | 5.29 | 5.03–6.46 | 90.4 | 89.7–93.9 | 17.1 |
| `agda-oxcide/workspace/workspace.agda` | 5.54 | 5.17–6.44 | 98.1 | 97.3–101.2 | 17.7 |
| `lib/alloc/alloc.agda` | 5.33 | 5.08–6.28 | 94.2 | 90.4–98.5 | 17.7 |
| `lib/incremental/incremental.agda` | 5.87 | 5.64–6.78 | 130.6 | 127.0–134.3 | 22.2 |
| `lib/json/json.agda` | 5.21 | 5.03–6.33 | 66.3 | 63.5–67.8 | 12.7 |
| `lib/json_rpc/json_rpc.agda` | 5.21 | 4.89–6.25 | 80.6 | 69.5–84.8 | 15.5 |
| `lib/text/build/build.agda` | 6.00 | 5.58–7.20 | 97.4 | 95.2–115.4 | 16.2 |
| `lib/text/index/index.agda` | 5.10 | 4.94–5.95 | 64.0 | 63.3–66.6 | 12.5 |
| `lib/text/intern/intern.agda` | 6.52 | 6.39–7.56 | 199.3 | 185.3–204.2 | 30.6 |
| `lib/text/scan/scan.agda` | 7.62 | 7.55–8.34 | 136.5 | 134.2–143.6 | 17.9 |
| `lib/text/source/source.agda` | 6.59 | 5.86–8.12 | 137.2 | 127.6–140.0 | 20.8 |
| `lib/text/text.agda` | 5.84 | 5.53–6.96 | 128.8 | 125.1–138.0 | 22.0 |
| `lib/text/utf8/utf8.agda` | 5.18 | 4.96–6.11 | 75.5 | 68.3–80.1 | 14.6 |
| `lib/tree/tree.agda` | 6.25 | 6.07–6.96 | 157.5 | 151.9–168.0 | 25.2 |

## What this does and does not show

Both tools do the same job with the same outcome on these inputs, and agx is
faster on every one of them. The inputs are small: the largest is 113 lines.
Most of each agx sample is process start and re-checking the embedded builtin
modules, which agx does from source on every run; it keeps no interface files.
Upstream reads its cached interfaces for `Agda.Builtin.*` and re-checks only
the given file, and it writes an interface file for that file. The two tools
therefore do not perform identical work, and the difference favours neither
consistently.

This is not evidence about large developments. It does not measure the
standard library, which agx cannot check yet, nor memory, incremental
re-checking, or scaling with file size. The measurements were taken on a shared
workstation without CPU affinity or frequency control, one run of the script,
with the two tools interleaved per file. Samples per file differ between the
tools (11 and 5).

agx accepts these files with fewer checks than upstream in two documented
places: under `--without-K` it does not restrict injectivity of indexed
constructors, and it does not check the sorts of datatype indices. Neither
check is expensive, but the comparison is not between identical checkers.
