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

## Follow-up on surviving render mutations

The reports at `c5dd020` exposed three observable gaps covered in this round.
The test for HIR names isolates each reserved character so a second character
cannot force quoting and hide a defect. The lossless tests cover the ranges
and order of `do` statements and the parameters and members of `data` and
`record` declarations.

| Renderer | Sites | Killed before → after | Survived before → after |
| --- | ---: | ---: | ---: |
| Lossless syntax | 287 | 169 → 190 | 118 → 97 |
| Checked HIR | 394 | 264 → 290 | 130 → 104 |

All sites compiled and none timed out. Comparing the surviving locations and
operators accounts for all 47 new detections. The lossless tests detect ten
mutations in `do` rendering, ten in `data` and `record` rendering, and one
in field block rendering. The HIR test detects 26 of the 33 mutations that
survived in bare-name classification and rendering. Both sides of the ASCII
cutoff require quotes for U+0080, where two of the remaining mutations differ.

## Tighten assertions on resource limits

Use `64f4c35` as the baseline and strengthen the existing named cases. The
checked HIR snapshot fits exactly 191 visits and depth 13. The test fixes
these expectations, checks that the bounded output matches the full dump,
and checks the error for each limit at zero and one below the requirement.
The lossless cases verify the final concrete row at depths around the
64-space indentation boundary. They also distinguish invalid negative
limits from valid zero budgets that are exhausted by the input.

| Renderer | Sites | Killed before → after | Survived before → after |
| --- | ---: | ---: | ---: |
| Lossless syntax | 287 | 190 → 200 | 97 → 87 |
| Checked HIR | 394 | 290 → 300 | 104 → 94 |

All sites compiled and none timed out. The HIR checks detect six skipped
visits in values, closures, case trees, arrays, and metavariable rows, plus
four validations that reject zero in place of a negative limit. The
lossless checks detect one indentation mutation and nine limit mutations.
Comparing the reports by location and operator found no new survivors.
