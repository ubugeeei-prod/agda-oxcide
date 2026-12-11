# Chapter 19: Built-ins

Cases for the [built-ins](../../../git/agda/doc/user-manual/language/built-ins.lagda.rst)
page of the Agda user manual, in the page's section order. Each case states
its expected Agda 2.8.0 outcome in its header. Most cases bind their own
types with `BUILTIN` pragmas and declare the `primitive`s they use, so the
binding itself is under test.

| Case | Expect | agx | Shows |
| --- | --- | --- | --- |
| `ex01_unit_binding` | accept | accept | `UNIT` on a field-less record. |
| `ex02_reject_unit_datatype` | reject | **accept (parity gap)** | `UNIT` must be a record. |
| `ex03_sigma_binding` | accept | accept | `SIGMA` on a universe-polymorphic dependent pair. |
| `ex04_reject_sigma_nondependent` | reject | **accept (parity gap)** | `SIGMA` on a non-dependent product. |
| `ex05_list_binding` | accept | reject: postulated `CHAR` unsupported | `LIST` with `Set → Set`, enabling string/list primitives. |
| `ex06_maybe_binding` | accept | reject: postulated `CHAR` unsupported | `MAYBE` and `primStringUncons`. |
| `ex07_bool_binding` | accept | accept | `BOOL`, `TRUE`, `FALSE` with unusual constructor names. |
| `ex08_reject_true_bound_to_definition` | reject | reject | `TRUE` must be a constructor. |
| `ex09_natural_binding` | accept | accept | `NATURAL` with free names and constructor order. |
| `ex10_reject_natural_wrong_shape` | reject | reject | `NATURAL` needs two constructors. |
| `ex11_reject_natural_rebinding` | reject | **accept (parity gap)** | A built-in is bound only once. |
| `ex12_nat_functions` | accept | reject: `_+_` recursing on its second argument | All seven `Nat` function built-ins. |
| `ex13_reject_wrong_natplus` | reject | reject | `NATPLUS` must really be addition. |
| `ex14_word64` | accept | reject: 2^64 literal outside the supported range | `Word64` conversions and wrap-around. |
| `ex15_integer_binding` | accept | reject: postulated `STRING` unsupported | `INTEGER`, `INTEGERPOS`, `INTEGERNEGSUC`. |
| `ex16_reject_integer_nullary_pos` | reject | reject | `INTEGERPOS` must take a natural number. |
| `ex17_float_primitives` | accept | reject: `Agda.Builtin.Float` not found | IEEE 754 float primitives and conversions. |
| `ex18_float_binding` | accept | reject: `FLOAT` unsupported | `FLOAT` on a postulate, with declared primitives. |
| `ex19_char_primitives` | accept | accept | Character primitives, wrap-around, surrogates, injectivity. |
| `ex20_reject_char_datatype` | reject | reject | `CHAR` must be a postulate. |
| `ex21_string_primitives` | accept | accept | String primitives, injectivity, surrogate replacement. |
| `ex22_reject_surrogate_char_literal` | reject | reject | Surrogate code points are not characters. |
| `ex23_equality_binding` | accept | accept | `EQUALITY` enables `rewrite`. |
| `ex24_equality_variant` | accept | reject: two-index variant unsupported | An identity type indexed by both endpoints. |
| `ex25_reject_equality_two_constructors` | reject | reject | An identity type has one constructor. |
| `ex26_erase_equality` | accept | reject: `Agda.Builtin.Equality.Erase` not found | `primEraseEquality` reduces to `refl`. |
| `ex27_trust_me` | accept | reject: `Agda.Builtin.TrustMe` not found | `primTrustMe` and the `eqString` example. |
| `ex28_reject_trust_me_safe` | reject | reject, for a different reason (module not found) | `--safe` forbids `Agda.Builtin.TrustMe`. |
| `ex29_renamed_sorts` | accept | reject: `--prop` unsupported | Renaming the sorts of `Agda.Primitive`. |
| `ex30_reject_sort_rebinding` | reject | reject, for a different reason (`TYPE` unsupported) | Sort built-ins cannot be bound again. |
| `ex31_unimported_sorts` | accept | reject: `--no-import-sorts` unsupported | Importing `Set` explicitly. |
| `ex32_reject_unimported_set` | reject | reject, for a different reason (option unsupported) | `--no-import-sorts` hides `Set`. |
| `ex33_universe_levels` | accept | reject: `LevelUniv` not in scope | Level built-ins and their equations. |
| `ex34_reject_level_rebinding` | reject | reject, for a different reason (`LEVEL` unsupported) | Level built-ins cannot be changed. |
| `ex35_sized_type_builtins` | accept | reject: `SIZEUNIV` unsupported | Size built-ins declare their own names. |
| `ex36_coinduction_builtins` | accept | reject: `INFINITY` unsupported | `INFINITY`, `SHARP`, `FLAT` for musical coinduction. |
| `ex37_io_builtin` | accept | reject: `IO` unsupported | `IO` on a postulated type former. |
| `ex38_reject_io_wrong_kind` | reject | reject, for a different reason (`IO` unsupported) | `IO` must be `Set → Set`. |
| `ex39_fromstring_binding` | accept | accept | `FROMSTRING` on a plain function. |
| `ex40_rewriting_relation` | accept | reject: `--rewriting` unsupported | `REWRITE` bound to the built-in equality. |
| `ex41_static_pragma` | accept | accept | `STATIC` on an interpreter. |
| `ex42_strictness` | accept | accept | `primForce`, `primForceLemma`, and `_$!_`. |

Not covered: the reflection built-ins, which belong to the reflection chapter.
The `FROMNAT` and `FROMNEG` built-ins are covered in
[chapter 18](../ch18_literal_overloading/README.md).
