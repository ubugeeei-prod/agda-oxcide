# Copying unescaped spans during literal decoding

Compare `87a0857` with [decision 0263](../../../decisions/0263_copy_unescaped_literal_spans.md)
on the same three [string display proof inputs](../2026_12_11_show_strings/README.md).
They are checked by both lanes with `agx check --max-bytes 33554432 --max-steps
100000000 FILE`. The expected result in the plain-input proof is a string
with escaped quote delimiters, so its 8 MiB run follows an escape and
exercises the changed path.
All 2,919 corpus outcomes and their diagnostics are identical. Both versions
accept 604 files, with zero incomplete results.

Release builds use OxCaml 5.4.0-ox9 and Dune 3.22.2 on an Apple M2 Max with
macOS 26.6.2. Each order uses three warmups and fifteen measured processes per
lane. Median peak RSS is identical in each comparison. The sparse workload
takes 4.0–4.2 times less wall time and executes 4.3 times fewer instructions.

| Input | Forward median ms, baseline / candidate | Reverse median ms, baseline / candidate | Median instructions, baseline / candidate |
| --- | ---: | ---: | ---: |
| Plain | 96.69 / 28.72 | 96.40 / 28.20 | 1,222M / 361M |
| Sparse | 136.99 / 34.52 | 138.19 / 33.00 | 1,748M / 403M |
| Dense | 19.32 / 17.22 | 20.00 / 17.21 | 247M / 224M |

[Samples](samples.csv)
