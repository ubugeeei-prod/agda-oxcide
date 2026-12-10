# Reading files directly into owned source bytes

Compare release builds of `ca6f04e` and that revision plus
[decision 0246](../../../decisions/0246_read_regular_files_into_owned_bytes.md).
Both use OxCaml 5.4.0-ox9 and Dune 3.22.2 on an Apple M2 Max with macOS 26.6.2.

The generated entry points import 32, 128, or 384 independent modules of
about 2.9 KB each. Each run checks reduction witnesses that refer to the
first and last imports. A separate input puts an 8 MiB comment before
one checked definition. Baseline and candidate produce identical standard
output on each file. Hyperfine 2.0.0 runs three warmups and nine
fresh processes per lane and order with a warm filesystem cache.
Acceptance and rejection match across all 2,919 pinned corpus files,
with 574 accepted and zero incomplete.

| Workload | Forward median ms, baseline / candidate | Reverse median ms, baseline / candidate |
| --- | ---: | ---: |
| 32 imports | 6.47 / 6.15 | 6.08 / 5.87 |
| 128 imports | 10.59 / 9.75 | 9.44 / 8.97 |
| 384 imports | 19.85 / 18.89 | 19.70 / 17.29 |
| 8 MiB regular file | 13.88 / 8.36 | 11.94 / 8.15 |
| 8 MiB standard input | 13.03 / 11.22 | 12.48 / 11.22 |

The 8 MiB regular file uses 13.55 MiB peak RSS with the candidate and
37.77 MiB with the baseline. Median instructions fall from 94.4–94.7
million to 75.9 million. Standard input uses 37.8 MiB in both builds.
At 384 imports the instruction count falls by about 14% and peak RSS
increases from 10.4 to 12.2 MiB. At 32 and 128 imports the peak falls by
about 1.6 and 1.4 MiB respectively.

Standard library controls use three warmups and 15 fresh samples per lane
and order. Median instructions fall 2.6% for `Data.Nat.Base` and 1.2–1.3%
for `Function.Bundles`. For `Algebra.Bundles`, median instructions rise
about 3%, wall time rises 1.4–5.0%, and peak RSS rises 0.58 MiB.

| Module | Forward median ms, baseline / candidate | Reverse median ms, baseline / candidate |
| --- | ---: | ---: |
| `Data.Nat.Base` | 27.60 / 27.03 | 26.43 / 26.59 |
| `Function.Bundles` | 59.76 / 59.44 | 57.88 / 57.57 |
| `Algebra.Bundles` | 76.69 / 77.79 | 74.97 / 78.75 |

[File samples](file_samples.csv), [standard input samples](stdin_samples.csv),
and [standard library samples](stdlib_samples.csv).
