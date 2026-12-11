# Language-server import edits

Both binaries use the pinned OxCaml 5.4.0-ox9 and Dune 3.22.2+ox with the
release profile. The baseline is `b9fc2ca`. The candidate is `b97e94c`.
The host is an Apple M5 with macOS 26.6.2. A Node.js 24.24.0 client measures
monotonic wall time from sending each framed `didChange` notification to
receiving the last expected diagnostics message. The client allows only one
edit at a time and discards the first ten edits of each session.

| Workload | Edits | Median (ms) | p95 (ms) | Documents rechecked per edit |
| --- | ---: | ---: | ---: | ---: |
| Single identity definition without imports, baseline | 1,500 | 0.022 | 0.063 | 1 |
| Single identity definition without imports, candidate | 1,500 | 0.023 | 0.063 | 1 |
| Standard library `Data.Nat.Base` and one dependent, candidate | 50 | 20.489 | 21.227 | 2 of 18 |

The control alternates the process order across six pairs of sessions with
250 measured edits each. The test file defines an identity function. Each
edit replaces a trailing comment, leaving the definitions the same.
[Raw control samples](control.csv)

The import case opens standard library v2.4's pinned `Data.Nat.Base`, a root
that imports it and defines `n : ℕ; n = zero` on separate lines, and 16 open
documents with a single independent definition each. The include directory is
the pinned library's `src`. Edits alternate a final comment in the open
standard-library file. The client expects diagnostics for that file and for
the dependent's original document version, with no checker error. A following
document-symbol response confirms there were no extra diagnostic publications.
The baseline does not support this import workload. [Raw import samples](stdlib.csv)

Binary SHA-256 before
`6dbf3fcff6b0358b39fac03e74a2bdf35518e5671de375b7f343f7b6a97531c3`.
Binary SHA-256 after
`db80d24aeaed6acd4b685857b36f115380d420224565c6382d07c5f199209f3d`.
