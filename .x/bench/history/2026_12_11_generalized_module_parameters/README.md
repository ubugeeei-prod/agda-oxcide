# Generalized module parameters

[Decision 0290](../../../decisions/0290_infer_generalized_module_parameters.md)
checks a reflexivity parameter before making the types it mentions rigid.
Agda 2.8.0 and agx check the colocated proof with the equality relation
and preserve the established order of hidden parameters. The previous
agx rejects the heterogeneous relation in the module telescope.

Of 2,919 pinned corpus outcomes, fourteen change from rejected to accepted,
all in agda-categories. These include the dagger, inverse, fibration, and
morphism modules. agda-categories now accepts 61 of 502 modules. The full
corpus accepts 674 with zero incomplete results. For 53 standard-library
roots the first diagnostic in `Data.List.Relation.Binary.Pointwise` moves
from line 167 to line 256.

Release builds use OxCaml 5.4.0-ox9 and Dune 3.22.2 on an Apple M2 Max
with macOS 26.6.2. The baseline is `93298ea`. Each order uses three
warmups and fifteen measured processes per lane. Median instructions
change by -0.49% to +0.18%.

| Module | Forward median ms, baseline / candidate | Reverse median ms, baseline / candidate |
| --- | ---: | ---: |
| `Data.Nat.Base` | 26.34 / 26.32 | 26.43 / 26.82 |
| `Function.Bundles` | 59.04 / 58.51 | 59.74 / 60.45 |
| `Algebra.Bundles` | 79.27 / 79.56 | 78.90 / 80.01 |

[Standard-library samples](stdlib_samples.csv)

## Fresh checks of Categories.Morphism

Both checkers accepted `Categories.Morphism` and all of its dependencies,
using agda-categories v0.3.0 at `02be9337` and standard library v2.4 at
`2a5a0dec`. Each lane uses one warmup and three measured processes.
Agda 2.8.0 runs with `--no-libraries --ignore-interfaces`. agx uses
`875eaa3`. Other repository verification was running during part of the
comparison. Median wall time differs by 118.7 times.

| Checker | Median wall time | Median CPU time | Median instructions | Median peak RSS |
| --- | ---: | ---: | ---: | ---: |
| agx | 0.146 s | 0.144 s | 1.28 billion | 42.1 MiB |
| Agda 2.8.0 | 17.27 s | 17.25 s | 141.88 billion | 388.2 MiB |

[Fresh source samples](categories_morphism_samples.csv)
