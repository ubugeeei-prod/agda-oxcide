# Exercise IR dumps with mutation testing

The lossless renderer from record 0179 and the declaration-led HIR renderer
from record 0180 have snapshots for typical output. Mutation reports identify
which output shapes and resource boundaries need a dedicated case.

Running the lossless suite in a clean mutation mirror first failed with every
mutant disabled. Dune had built the executable but its snapshot baselines
were missing from the build directory. The runner now requests colocated
`.snap` files as build targets for each selected test directory. A second
failure in the HIR renderer exposed a mode inference difference: a
polymorphic comparison narrowed a condition's boolean argument at a
`shared` call site. The condition wrapper now uses `Bool.equal`. Both
regressions have command tests that build and run in fresh repositories.
[OxCaml mode crossing](https://oxcaml.org/documentation/modes/intro/)

```sh
./x mutate agda-oxcide/syntax/dump
./x mutate agda-oxcide/semantics/dump
```

Measured on Apple Silicon with the pinned OxCaml switch using `6c8b652` as the
baseline. All sites compiled and none timed out in these runs.

| Renderer | Sites | Killed before → after | Survived before → after |
| --- | ---: | ---: | ---: |
| Lossless syntax | 287 | 115 → 169 | 172 → 118 |
| Checked HIR | 394 | 228 → 264 | 166 → 130 |

The new cases check concrete byte ranges and ordering for import directives
and clause details, accepted nesting at the boundary, control and malformed
byte escapes, natural literal output, and exact HIR node and depth limits.
The remaining report includes missing cases such as `do` notation in the
syntax dump and metavariable output in HIR, as well as guards whose effect is
duplicated by a later bound check. Further cases can target those output
forms as their fixtures become available.
