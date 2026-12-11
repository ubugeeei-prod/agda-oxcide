# Flat modality

Cases for the Agda user manual page `language/flat`: the crisp attribute
`@♭`/`@flat` under `--cohesion`, and matching on crisp arguments under
`--flat-split`.

| Case | Expect | Shows |
| --- | --- | --- |
| `ex01_flat_modality` | accept | The `♭` type and its counit |
| `ex02_crisp_unit` | accept | A crisp variable fills a crisp argument |
| `ex03_cohesive_unit` | reject | An ordinary variable cannot fill a crisp argument |
| `ex04_flat_keyword` | accept | `@flat` as a synonym for `@♭` |
| `ex05_flat_needs_cohesion` | reject | `@♭` needs `--cohesion` |
| `ex06_cohesion_infective` | reject | `--cohesion` is infective on imports |
| `ex07_flat_split_sum` | accept | Matching on a crisp sum makes its fields crisp |
| `ex08_flat_match_without_split` | reject | Matching on a crisp argument needs `--flat-split` |
| `ex09_flat_subst` | accept | Refining crisp variables with a crisp equality |
| `ex10_cohesive_equality_proof` | reject | An ordinary equality cannot refine crisp variables |
| `ex11_flat_split_implies_cohesion` | accept | `--flat-split` alone enables the attribute |
| `ex12_flat_split_under_cubical` | accept | Crisp matching under `--cubical` warns `UnsupportedIndexedMatch` |

## agx status

Checked at the commit that added this chapter. agx refuses all 12 cases
at "unsupported syntax: expected @0 or @erased". None of the 5 rejected
cases is accepted.
