# Enumeration inference by result type

Compare `8ef6d7bad18cb4ca8e9aec5e277cbd3f1d321f59` with
`b62ad6ca10f4ec8d75049cd5864fb46097807165`. Both executables were built with
OxCaml 5.4.0-ox9 and Dune 3.22.2 in the release profile. This run uses the
same standard library pin, eleven roots, three controls, and sample procedure
as the [sequential let replay](../2026_12_11_sequential_let_shadowing/README.md).

Ten roots previously stop at the unsolved argument in
`Data.List.Relation.Unary.Any.Properties` at 690:3. Those ten roots now reach
the universe level comparison at 710:50. One root succeeds in both lanes.
The pinned Agda 2.8.0 executable accepts `Any.Properties`.

The three successful controls produce identical output and exit codes in both
lanes. Other workloads ran on the host during collection, so the elapsed time
variation prevents a wall-time conclusion from these samples.

| Module | Median elapsed ms, before / after | Median instructions change | Median cycles change | Median peak RSS change |
| --- | ---: | ---: | ---: | ---: |
| `Data.Nat.Base` | 61.13 / 52.34 | −1.14% | −2.73% | +0.04% |
| `Function.Bundles` | 134.99 / 146.02 | −0.02% | +1.21% | +0.12% |
| `Algebra.Bundles` | 186.74 / 204.43 | +0.20% | −0.32% | −0.69% |

[Control samples](samples.csv) · [Compatibility replay](replay.csv)

See [decision 0328](../../../decisions/0328_discriminate_enum_result_types.md)
for the inference rule and test cases.
