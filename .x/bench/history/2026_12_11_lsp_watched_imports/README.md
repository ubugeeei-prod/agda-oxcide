# Watched-import controls

Compare the release binaries at `4ebae47` and `c216bc4` on an Apple M5
with macOS 26.6.2, OxCaml 5.4.0+ox, and Dune 3.22.2. Each workload
runs six paired rounds with alternating process order. Each process
discards eight warmup exchanges and records 50 exchanges. The benchmark
validates diagnostics and document versions, and both binaries send
identical frame sizes.

| Control | Baseline p50 (ms) | Candidate p50 (ms) | Baseline p95 (ms) | Candidate p95 (ms) |
| --- | ---: | ---: | ---: | ---: |
| Byte-identical 256 KiB full update | 0.160 | 0.158 | 0.243 | 0.223 |
| 256 KiB document range edit | 0.046 | 0.046 | 0.071 | 0.069 |
| Open snapshots for eight imports | 0.033 | 0.034 | 0.040 | 0.042 |

The controls exercise existing request paths with the client watcher capability
disabled. [Raw samples](control.csv)

A separate native stdio smoke case registered the watcher, opened a dependency
root, and edited and deleted a closed transitive import on disk. The same
root version produced the expected type and missing-module diagnostics. The
diagnostic cleared after the file was recreated.

Baseline SHA-256
`ce99c017c7049e2013247b4a88133f0e3e8361b55cd4a991e0307733ffc2fa16`.
Candidate SHA-256
`b26f491c7dc9dedebc5d5d3be871688c6efa04859813ea12db1cfd093f376954`.
