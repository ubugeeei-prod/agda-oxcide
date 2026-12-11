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
