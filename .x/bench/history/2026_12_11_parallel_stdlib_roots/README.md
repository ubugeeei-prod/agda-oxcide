# Parallel checks of standard library modules

Release build `50cdd71` checks the 46 accepted roots in `Data.Nat`,
`Data.Product`, and `Data.Vec` from the pinned Agda standard library v2.4
revision `2a5a0dec0a3cb5c87468ce101388a513d39dbf10`. Use OxCaml 5.4.0-ox9
and Dune 3.22.2 on an Apple M2 Max with macOS 26.6.2.

Hyperfine 2.0.0 runs one warmup and five fresh processes per worker count
in forward and reverse order, with a warm filesystem cache. Each process
starts with an empty checked-module cache. Every run succeeds and stdout
matches byte for byte across worker counts. The stdout SHA-256 is
`1bfd9cbefca1a7af5aeb1d20878db9d9054c4cb120fa3be94b5759613d610c39`.

Run from the repository root with the same ordered input list for each
value of `jobs`.

```sh
jobs=8
xargs agx check --include .x/fixtures/git/standard_library/src --jobs "$jobs" \
  < .x/bench/history/2026_12_11_parallel_stdlib_roots/roots.txt
```

| Workers | Wall s, forward / reverse | CPU s, forward / reverse | Peak RSS MiB, forward / reverse |
| ---: | ---: | ---: | ---: |
| 1 | 4.898 / 4.864 | 4.896 / 4.862 | 123.33 / 123.53 |
| 2 | 2.505 / 2.500 | 4.895 / 4.895 | 240.25 / 236.14 |
| 4 | 1.452 / 1.464 | 5.144 / 5.178 | 456.52 / 464.16 |
| 8 | 0.900 / 0.894 | 5.650 / 5.684 | 658.16 / 656.48 |

Eight workers reduce elapsed time by 5.44× in both orders and consume
15–17% more total CPU time. Peak RSS rises by approximately 534 MiB.

[Ordered roots](roots.txt) · [All 40 samples](samples.csv)
