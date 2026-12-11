# Language-server I/O baseline

Run `./x benchmark .tools/lsp_io_measurements` from a clean checkout at
`a0dc66b`. The release builds used OxCaml 5.4.0+ox and Dune 3.22.2 on
Apple M5 with macOS 26.6.2. Each workload ran in a separate server with
five warmup exchanges followed by 31 samples. Request and response sizes
include frame headers.

| Workload | Wall p50 (ms) | Wall p95 (ms) | Median request (bytes) | Median response (bytes) |
| --- | ---: | ---: | ---: | ---: |
| `stdio_4k` | 0.013 | 0.021 | 4,340 | 217 |
| `stdio_256k` | 0.164 | 0.187 | 262,390 | 217 |
| `outline_512` | 0.468 | 0.798 | 208 | 108,922 |
| `imports_disk` | 0.113 | 0.126 | 301 | 217 |
| `imports_overlay` | 0.034 | 0.045 | 301 | 217 |

The two import workloads check the same eight-module chain and send the same
diagnostics. The disk files were prepared before the timed exchanges. These
wall figures include server work and normal OS page caching.
[Raw samples](lsp_io.csv)

The agx binary SHA-256 was
`836daefc761db070b59c226fa796561c1d634d89966b4563204e6508dd94d95c`.
The benchmark driver SHA-256 was
`df4f986d517bd65a9531c45619a4296003211de82b1a621458424c94a9a36eec`.
