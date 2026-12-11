# Chapter 22: Generalization of declared variables

Cases for the [generalization of declared variables](../../../git/agda/doc/user-manual/language/generalization-of-declared-variables.lagda.rst)
page of the Agda user manual, in the page's section order. Each case states
its expected Agda 2.8.0 outcome in its header. `ex18_exported_variables` is
the module that the import cases use.

| Case | Expect | agx | Shows |
| --- | --- | --- | --- |
| `ex01_generalized_parameters` | accept | accept | `ℓ` becomes a parameter, `n` a constructor argument. |
| `ex02_reject_undeclared_name` | reject | reject | Only declared variables are generalized. |
| `ex03_reject_generalizing_term` | reject | reject | No generalization in definition bodies. |
| `ex04_submodule_telescope` | accept | accept | Module telescopes are generalized. |
| `ex05_nested_generalization` | accept | accept | `A : Set ℓ` also generalizes `A.ℓ`. |
| `ex06_deep_nesting` | accept | accept | `x : A : Set ℓ` nests three deep. |
| `ex07_solved_nested_level` | accept | accept | A solved nested level is not generalized. |
| `ex08_independent_levels` | accept | accept | Nested variables are local to each variable. |
| `ex09_unified_context_metas` | accept | accept | Unified nested metas in `assoc`. |
| `ex10_partially_solved_meta` | accept | reject: unsolved implicit argument | A partially solved meta generalizes its rest. |
| `ex11_underscore_level` | accept | accept | `Set _` in a `variable` block. |
| `ex12_unnamed_meta_names` | accept | reject: unsolved implicit argument | `v : V _ _` gives `v.A` and `v.2`. |
| `ex13_reject_hierarchical_named_argument` | reject | reject | `{A.ℓ = …}` is not a valid named argument. |
| `ex14_placement_order` | accept | accept | Bindings in order of first mention. |
| `ex15_inner_signature_parent` | accept | accept | Inner signatures generalize in the parent. |
| `ex16_indexed_datatypes` | accept | accept | Index-only variables become indices. |
| `ex17_instanceargs_and_irrelevance` | accept | reject: `open … {{...}}` unsupported | Instance and irrelevant variables. |
| `ex18_exported_variables` | accept | accept | Variables are exported unless private. |
| `ex19_imported_variables` | accept | accept | Imported variables are generalized. |
| `ex20_reject_hidden_generalizable_name` | reject | reject | Private variables are not exported. |
| `ex21_erased_generalizable` | accept | reject: erasure checking unsupported | `@0` variables generalize as erased. |
| `ex22_reject_erased_generalizable_use` | reject | reject, for a different reason (erasure unsupported) | Erased variables cannot be used at run time. |

Not covered: interactive hole behaviour (the "Interaction" section), which
batch checking cannot observe.
