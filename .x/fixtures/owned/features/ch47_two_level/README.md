# Two-level type theory

Cases for the Agda user manual page `language/two-level`: the outer
universes `SSet`, strict equality, the elimination restriction from
inner to outer types, sorts of function and record types, and
`--cumulativity`.

| Case | Expect | Shows |
| --- | --- | --- |
| `ex01_strict_universe` | accept | An outer copy of an inner type |
| `ex02_strict_equalities` | accept | Strict equality satisfies UIP under `--without-K` |
| `ex03_fibrant_uip` | reject | Inner equality does not |
| `ex04_strict_to_fibrant` | accept | Strict equality implies inner equality |
| `ex05_fibrant_to_strict` | reject | Inner equality cannot be eliminated into `SSet` |
| `ex06_strict_naturals` | accept | Outer naturals map into inner naturals |
| `ex07_naturals_to_strict` | reject | Inner naturals cannot be eliminated into `SSet` |
| `ex08_empty_strict_to_empty` | accept | The disputed map from the outer to the inner empty type |
| `ex09_mixed_function_type` | accept | A function type with an outer side lives in `SSet` |
| `ex10_mixed_function_as_set` | reject | Such a function type is not in `Set` |
| `ex11_outer_member_of_inner_type` | reject | A record in `Set` cannot have an outer field |
| `ex12_sset_needs_two_level` | reject | `SSet` needs `--two-level` |
| `ex13_cumulative_coercion` | accept | With `--cumulativity`, `Set` is a subtype of `SSet` |
| `ex14_strict_uip_under_cubical` | accept | The outer level is not homotopical under `--cubical` |

## agx status

Checked at the commit that added this chapter. agx refuses all 14 cases.
All but ex12 stop at "unsupported: option --two-level". ex12 is rejected
with "not in scope: SSet", while Agda reports the disabled universe.
None of the 6 rejected cases is accepted.
