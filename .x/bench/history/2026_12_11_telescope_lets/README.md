# Let bindings in function telescopes

Compare release builds of the mixed `with` implementation and that revision
plus [decision 0221](../../../decisions/0221_telescope_let_bindings.md).
Both use OxCaml 5.4.0-ox9 and Dune 3.22.2 on an Apple M2 Max with macOS 26.6.2.

All 2,919 corpus outcomes match, with 477 files accepted and every check
complete. `Data.List.Properties` now checks the let binding at line 1337
and next reaches a mixed-visibility typed binder at line 1368. That binder
accounts for 75 first diagnostics in the standard library.

Fresh-process Hyperfine 2.0.0 samples use a warm filesystem cache, three
warmups and 15 samples per lane in each order. Median instruction counts
increase by 0.09–0.22% and median peak RSS differences stay below 0.02 MiB.
`Data.Nat.Base` takes 0.74–0.77 ms longer in both orders.

| Module | Forward median ms | Reverse median ms |
| --- | ---: | ---: |
| `Data.Nat.Base` | 26.68 / 27.45 | 26.53 / 27.27 |
| `Function.Bundles` | 59.56 / 59.57 | 59.46 / 59.52 |
| `Algebra.Bundles` | 77.25 / 76.94 | 77.24 / 76.94 |

[All 180 samples](samples.csv)
