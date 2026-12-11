# Cubical

Cases for the Agda user manual page `language/cubical`. ex01 sets up the
interval operations and path helpers that later cases import.

| Case | Expect | Shows |
| --- | --- | --- |
| `ex01_path_basics` | accept | Paths as interval lambdas: `refl`, `sym`, `cong`, squares |
| `ex02_de_morgan_laws` | accept | The interval's De Morgan laws hold definitionally |
| `ex03_interval_not_a_set` | reject | `I` lives in `IUniv`, not `Set` |
| `ex04_typed_lambda_path` | accept | A typed interval lambda is a function |
| `ex05_typed_lambda_not_path` | reject | A typed lambda cannot form a path |
| `ex06_definitional_path_laws` | accept | `sym` and `cong` laws hold by `refl` |
| `ex07_function_extensionality` | accept | Function extensionality |
| `ex08_paths_need_cubical` | reject | Cubical builtins need a cubical mode |
| `ex09_transport_and_j` | accept | `transp`, transport, J, and J's propositional computation rule |
| `ex10_transp_side_condition` | reject | `transp` at `i1` needs a constant type line |
| `ex11_partial_elements` | accept | Face clauses, overlapping faces, and empty `Partial i0` |
| `ex12_partial_faces_disagree` | reject | Overlapping faces must agree |
| `ex13_partial_face_missing` | reject | Faces must cover the formula |
| `ex14_cubical_subtypes` | accept | `Sub`, `inS`, `outS`, and their computation |
| `ex15_homogeneous_composition` | accept | `hcomp`, `hfill`, and path composition |
| `ex16_hcomp_base_mismatch` | reject | The `hcomp` base must match the sides |
| `ex17_glue_univalence` | accept | Glue types, `ua`, and `uaβ` |
| `ex18_circle_and_torus` | accept | Higher inductive types and their eliminators |
| `ex19_hit_boundary_mismatch` | reject | Path-constructor clauses must respect boundaries |
| `ex20_propositional_truncation` | accept | A recursive, parameterised higher inductive type |
| `ex21_hit_missing_path_case` | reject | Path constructors need clauses |
| `ex22_indexed_transport` | accept | Indexed matching that computes on transports |
| `ex23_unsupported_indexed_match` | accept | Matches that trigger `UnsupportedIndexedMatch` |
| `ex24_head_stuck_on_transport` | reject | Such a match does not compute on a transport |
| `ex25_erased_motive_match` | reject | An erased motive cannot be transported in indexed matching |
| `ex26_erased_glue` | accept | `--erased-cubical` allows Glue in erased definitions |
| `ex27_glue_not_erased` | reject | `--erased-cubical` refuses Glue at runtime |
| `ex28_cubical_k_unsafe` | reject | `--safe` refuses `--cubical` combined with `--with-K` |

Not covered: cubical identity types. The manual lists them, but pinned
Agda 2.8.0 has no `Agda.Builtin.Cubical.Id` module.

## agx status

Checked at the commit that added this chapter. agx refuses all 28 cases.
Most stop at "unsupported: option --cubical". ex08 stops at "module not
found: Agda.Builtin.Cubical.Path". ex25 and ex26 stop at "unsupported:
erasure checking". ex27 stops at "unsupported: option --erased-cubical".
None of the 13 rejected cases is accepted.
