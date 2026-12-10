# Mixed-visibility typed binders

Compare release builds of `c908a29` and that revision plus
[decision 0222](../../../decisions/0222_mixed_telescope_bindings.md).
Both use OxCaml 5.4.0-ox9 and Dune 3.22.2 on an Apple M2 Max with macOS 26.6.2.

All 2,919 corpus outcomes match, with 477 files accepted and no incomplete
checks. `Data.List.Properties` now checks the mixed binder at line 1368.
It next reaches a second consecutive `with` at line 1675, which accounts
for 75 first diagnostics in the standard library.

Fresh-process Hyperfine 2.0.0 samples use a warm filesystem cache, three
warmups and 15 samples per lane in each order. `Algebra.Bundles` uses 1.4%
fewer instructions and approximately 1 MiB less peak RSS. Instruction
counts on the other two controls decrease by 0.07–0.16%.

| Module | Forward median ms | Reverse median ms |
| --- | ---: | ---: |
| `Data.Nat.Base` | 27.75 / 26.09 | 27.08 / 26.45 |
| `Function.Bundles` | 59.33 / 57.23 | 60.13 / 57.29 |
| `Algebra.Bundles` | 74.52 / 73.82 | 74.39 / 73.81 |

[All 180 samples](samples.csv)
