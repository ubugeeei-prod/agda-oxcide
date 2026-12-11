# Sequential let shadowing

Compare `9c02d655661fcd46ee380578376a0e68fd9cf995` with
`30fc97010b476b2c864c2a9339c4a86bfc776ddb` on standard library commit
`2a5a0dec0a3cb5c87468ce101388a513d39dbf10`. Both executables were built with
OxCaml 5.4.0-ox9 and Dune 3.22.2 in the release profile. The host was an
Apple M5 Pro with 15 cores, 48 GiB RAM, and macOS 26.4.1.

The replay covers `Data.List.Relation.Unary.Any.Properties` and every Agda
source in this pin containing its qualified module name. Each row invokes
`agx check --diagnostics json --include <stdlib-src> <root>` in a fresh
process. Ten roots reach an unsolved implicit at 485:53 after the fix. Their
previous first diagnostic was the equality mismatch at 254:9. One root is
accepted in both lanes. The replay records first diagnostics and exit codes.

Three accepted controls use the same fresh-process invocation with compact
diagnostics and produce identical standard output and exit codes in both
lanes. After three warmup pairs, eight sample pairs alternate order. The
host ran other workloads during collection. Elapsed times include process
launch, and their variation prevents a wall-time conclusion from this run.
Counters and peak resident bytes come from macOS `/usr/bin/time -lp`.

| Module | Median elapsed ms, before / after | Median instructions change | Median cycles change | Median peak RSS change |
| --- | ---: | ---: | ---: | ---: |
| `Data.Nat.Base` | 70.20 / 83.21 | +0.38% | +0.94% | +0.28% |
| `Function.Bundles` | 190.94 / 178.33 | +0.32% | −0.42% | −0.15% |
| `Algebra.Bundles` | 161.46 / 176.17 | +0.10% | −0.25% | +0.39% |

[Control samples](samples.csv) · [Compatibility replay](replay.csv)

See [decision 0319](../../../decisions/0319_scope_sequential_let_bindings.md)
for the minimized positive and negative cases and upstream comparison.
