# Foreign function interface

Cases for the Agda user manual page `language/foreign-function-interface`.
The oracle only type-checks: the cases cover how `FOREIGN` and `COMPILE`
pragmas are accepted, ignored, or refused during checking, not the code
that a backend generates.

| Case | Expect | Shows |
| --- | --- | --- |
| `ex01_foreign_ghc_code` | accept | One-line and block `FOREIGN GHC` pragmas |
| `ex02_haskell_handle_type` | accept | The `type` form of `COMPILE` for a postulated type |
| `ex03_datatype_mapping` | accept | The `data` form for a datatype |
| `ex04_tree_mapping` | accept | The `data` form for an inductive record |
| `ex05_postulated_functions` | accept | Haskell functions bound to postulates |
| `ex06_compiled_axiom_has_no_value` | reject | A compiled postulate has no definition for the type checker |
| `ex07_compiled_definition` | accept | Type checking uses the Agda definition of a compiled function |
| `ex08_export_as` | accept | The `as` form exports a function to Haskell |
| `ex09_polymorphic_binding` | accept | Haskell code discards type arguments |
| `ex10_level_polymorphic_type` | accept | A phantom type synonym absorbs levels |
| `ex11_class_dictionary` | accept | A class constraint passed as an instance-argument dictionary |
| `ex12_javascript_compile` | accept | `COMPILE JS` for a datatype and its constructors |
| `ex13_compile_imported_name` | accept | A pragma for an imported name is ignored with a warning |
| `ex14_compile_unknown_name` | accept | A pragma for an unknown name is ignored with a warning |
| `ex15_foreign_under_safe` | accept | `--safe` allows `FOREIGN` |
| `ex16_compile_under_safe` | reject | `--safe` refuses `COMPILE` |

## agx status

Checked at the commit that added this chapter. agx accepts 11 of the 14
accept cases. ex05, ex09, and ex11 stop at "module not found:
Agda.Builtin.IO". Of the 2 reject cases, agx rejects ex06 with a type
mismatch and accepts ex16.

Parity bug: agx accepts ex16, a `COMPILE` pragma under `--safe`.
