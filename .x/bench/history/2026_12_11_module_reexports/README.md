# Module re-export parameters

Compare release builds of `040f720` and that revision with
[decision 0203](../../../decisions/0203_module_reexport_parameters.md).
Both use OxCaml 5.4.0-ox9 and Dune 3.22.2 on an Apple M2 Max with 96 GiB RAM
and macOS 26.6.2. The standard library v2.4 fixture is pinned at
`2a5a0dec0a3cb5c87468ce101388a513d39dbf10`.

The corpus collector with `--fixture standard_library --jobs 8` finds
338 accepted modules, up from 316 of 1,187, with no new rejections or
incomplete checks. `Algebra.Consequences.Propositional` and
`Algebra.Properties.Group` are among the new accepts. `Data.Fin.Base` still
stops at `zero` in the pair in `quotRem`.

Run `agx check --include SRC SRC/MODULE.agda` in fresh processes with Hyperfine
2.0.0, three warmups and 15 samples per lane in each of two runs. The filesystem
cache is warm. Reverse the order in the second run. Each cell reports the
baseline and candidate median wall time in ms. Instruction counts differ by
less than 0.09% in all pairs. Median peak RSS differs by at most 0.21 MiB.

| Module | Forward | Reverse |
| --- | ---: | ---: |
| `Data.Nat.Base` | 27.02 / 27.18 | 27.06 / 27.70 |
| `Function.Bundles` | 62.06 / 63.10 | 62.87 / 62.27 |
| `Algebra.Bundles` | 78.72 / 78.38 | 77.70 / 77.97 |

[All 180 samples](samples.csv)
