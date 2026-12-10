# Reconstructing indexed constructor arguments

[Decision 0268](../../../decisions/0268_recover_indexed_constructor_arguments.md)
checks `Data.Fin.Properties` and its 298 definitions. The colocated `Index`
proof is checked by both Agda 2.8.0 and agx. An executable negative case keeps
the argument unresolved when two constructors reproduce the expected result.
Six standard-library files and three agda-categories files newly check. The
corpus accepts 613 of 2,919 files, with every previously accepted file still
checking and zero incomplete results.

Release control builds use OxCaml 5.4.0-ox9 and Dune 3.22.2 on an Apple M2 Max
with macOS 26.6.2. Compare `c820a8d` and that revision with the new recovery
rule. Both orders use three warmups and fifteen measured processes per lane.
A separate second pass over postponed equations increased median instructions
by 4.4–4.6% on `Function.Bundles`. Borrowing the recovery function in the
existing pass brings the difference below 0.1% on `Function.Bundles`. Across
all three controls the largest median instruction increase is 0.3%, and
peak RSS medians differ by at most 80 KiB.

| Module | Forward median ms, baseline / candidate | Reverse median ms, baseline / candidate |
| --- | ---: | ---: |
| `Data.Nat.Base` | 26.68 / 26.15 | 25.23 / 25.81 |
| `Function.Bundles` | 57.42 / 58.28 | 56.76 / 57.08 |
| `Algebra.Bundles` | 77.55 / 76.40 | 76.31 / 78.11 |

[Standard library samples](stdlib_samples.csv)

## Fresh source checks of `Data.Fin.Properties`

Compare agx `a126006` with Agda 2.8.0 on the same standard library source
tree at `2a5a0dec0a3cb5c87468ce101388a513d39dbf10`. Each tool ran three fresh
processes on the same machine after a successful check of the fixture. Agda
used `--no-libraries --ignore-interfaces -i SRC`. agx used `check --include
SRC`. Both accepted `Data.Fin.Properties` and its imports from source.

| Tool | Median wall time | Median CPU time | Median instructions | Median peak RSS |
| --- | ---: | ---: | ---: | ---: |
| agx | 507.02 ms | 505.30 ms | 4,508M | 102.59 MiB |
| Agda 2.8.0 | 56.28 s | 56.27 s | 476,292M | 964.78 MiB |

The agx median is 111 times faster with 9.4 times lower peak RSS for this
source check.

[Data.Fin.Properties samples](fin_samples.csv)
