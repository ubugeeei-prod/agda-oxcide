# ch25: Coverage checking

Owned conformance cases for the Agda user manual page
[coverage-checking](../../../git/agda/doc/user-manual/language/coverage-checking.lagda.rst).
Each case runs as `agda --no-libraries -i .x/fixtures/owned/features <file>`
with its own `OPTIONS`. The agx status records `agx check` at the commit that
added the case. A reject case that agx accepts is a parity gap.

agx status: of 14 accept cases, agx accepts 12; of 11 reject cases, agx rejects 10.

- `ex01_every_case_covered`: accept; agx accepts. Matching on one argument of a simple data type needs a clause for each constructor.
- `ex02_missing_case`: reject; agx rejects. Leaving out the clause for `amber` makes the definition incomplete.
- `ex03_missing_case_false_proof`: reject; agx rejects. A false proof by omission: skipping the `zero` case would turn `nat-empty` into a proof that Nat is empty, and `absurd` into ⊥.
- `ex04_catchall_last`: accept; agx accepts. A variable or wildcard pattern in the last clause covers the remaining constructors.
- `ex05_non_covering_pragma`: accept; agx rejects (not yet supported). NON_COVERING in front of the type signature turns the check off for one definition.
- `ex06_non_covering_under_safe`: reject; agx rejects. NON_COVERING is unsafe, so --safe forbids it.
- `ex07_absurd_clause`: accept; agx accepts. A function out of an empty type has a single absurd clause with no right-hand side.
- `ex08_absurd_on_inhabited`: reject; agx rejects. An absurd pattern is only allowed when the type is evidently empty; `Unit` has a constructor, so `()` cannot prove ⊥ from it.
- `ex09_all_combinations`: accept; agx accepts. Matching on several arguments needs a case for each combination of constructors.
- `ex10_missing_combination`: reject; agx rejects. Each argument is covered on its own, but the combination `true false` is missing.
- `ex11_combination_catchall`: accept; agx accepts. A final catchall over both arguments replaces the remaining combinations.
- `ex12_copattern_each_projection`: accept; agx accepts. A definition by copatterns needs exactly one clause per field.
- `ex13_copattern_missing`: reject; agx rejects. Omitting the clause for the field `age` leaves the record incomplete.
- `ex14_indexed_head`: accept; agx accepts. `head` on a non-empty vector needs no case for `[]`: its index `0` conflicts with `suc m`.
- `ex15_indexed_head_any_length`: reject; agx rejects. When the length is arbitrary, `[]` is possible and must be covered.
- `ex16_indexed_zip`: accept; agx accepts. Two vectors of the same length need no mixed `[]`/`_∷_` cases.
- `ex17_indexed_absurd`: accept; agx accepts. When every constructor's index conflicts, a single absurd clause is required, as for an empty type.
- `ex18_omitted_absurd`: accept; agx accepts. The absurd clause `lookup [] ()` may be omitted: removing that node of the case tree leaves every other internal node with a child.
- `ex19_absurd_inferred`: accept; agx accepts. No clause splits on the `Fin` argument, yet the missing `zero` length case may be omitted: the checker finds that `Fin 0` is empty by itself.
- `ex20_cyclic_index`: accept; agx accepts. `n ≡ suc n` has no solution (the occurs check fails on constructors), so its absurd pattern is accepted.
- `ex21_occurs_under_function`: reject; agx accepts **(wrong acceptance)**. `n ≡ suc (pred n)` is not a cycle: `pred n` is not a constructor form and the equation holds for n = 1.
- `ex22_stuck_index`: reject; agx rejects. Splitting needs the indices to unify; `n + m` is a stuck function application, so matching on `refl` against `zero` cannot proceed.
- `ex23_exact_split_catchall`: accept; agx rejects (not yet supported). With --exact-split, a catchall clause that does not hold definitionally must be marked with the CATCHALL pragma.
- `ex24_exact_split_unmarked`: reject; agx rejects. Without the pragma, --exact-split reports the catchall clause, because `same true false` does not reduce by it definitionally.
- `ex25_literal_patterns`: reject; agx rejects. Literal patterns on a built-in type with infinitely many values need a catchall clause.
