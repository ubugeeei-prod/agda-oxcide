# Natural division and modulo helpers

Base revision `abc74973ab3dfa16cf82c114ab87e1ad14abf8b3`. Both
binaries used the Dune release profile with OxCaml `5.4.0-ox9` on an Apple M5
running macOS arm64. Each workload matched exit status, stdout, and stderr
between builds. Hyperfine 2.0.0 recorded sixteen runs after three warmups per
binary.

| Checked inputs | Baseline wall mean ± SD | Refactored wall mean ± SD | Baseline instructions | Refactored instructions | Peak RSS, both |
| --- | ---: | ---: | ---: | ---: | ---: |
| 4,096 closed arithmetic proofs | 23.4 ± 0.3 ms | 22.8 ± 0.4 ms | 474.3 M | 474.2 M | 26.6 MiB |
| Three standard-library modules | 277.9 ± 3.1 ms | 269.6 ± 2.1 ms | 4,813.0 M | 4,812.1 M | 114.1 MiB |

The binary runs were grouped by variant. The wall-time samples showed no
slowdown in this run. The instruction counts were within 0.03% in both
workloads.

Run `agx check --jobs 1 --diagnostics compact --color never` on
`Arithmetic.agda`. Generate its 4,096 proofs with the following header and
four declarations for each `i` from 1 through 1,024. Substitute decimal
numerals for the expressions in braces. Each declaration has body `refl`.

```agda
module Arithmetic where
open import Agda.Builtin.Nat
open import Agda.Builtin.Equality

divAbove{i} : div-helper 5 2 {3 * i + 5} 2 ≡ {i + 6}
modAbove{i} : mod-helper 5 2 {3 * i + 5} 2 ≡ 2
divAt{i} : div-helper 5 {i} {i} {i} ≡ 5
modAt{i} : mod-helper 5 {i} {i} {i} ≡ {i + 5}
```

Use the same command with `--include <stdlib/src>` for
`Data/Nat/Properties.agda`, `Function/Bundles.agda`, and `Algebra/Bundles.agda`,
in that order. The standard library was pinned to
`2a5a0dec0a3cb5c87468ce101388a513d39dbf10`.

[Hyperfine samples](hyperfine.csv)
