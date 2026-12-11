# Chapter 17: Pattern synonyms

Cases for the [pattern synonyms](../../../git/agda/doc/user-manual/language/pattern-synonyms.lagda.rst)
page of the Agda user manual, in the page's section order. Each case states
its expected Agda 2.8.0 outcome in its header.

| Case | Expect | agx | Shows |
| --- | --- | --- | --- |
| `ex01_synonyms_on_both_sides` | accept | accept | Synonyms as patterns and as expressions. |
| `ex02_unused_synonym_unchecked` | accept | accept | Definitions are not type checked. |
| `ex03_reject_ill_typed_expansion` | reject | reject | The expansion is type checked at its use. |
| `ex04_reject_unbound_name` | reject | reject | Right-hand variables must be parameters. |
| `ex05_reject_repeated_binder` | reject | reject | The right-hand side must be linear. |
| `ex06_reject_lambda_body` | reject | reject | The right-hand side must be a pattern. |
| `ex07_wildcard_synonym` | accept | accept | A wildcard inside a synonym. |
| `ex08_reject_wildcard_synonym_expression` | reject | reject | As an expression, the wildcard stays unsolved. |
| `ex09_universe_codes` | accept | accept | Synonyms for universe codes, including an operator. |
| `ex10_overloaded_synonyms` | accept | accept | Same-shape overloads for `List` and `Vec`. |
| `ex11_reject_different_shapes` | reject | reject | Overloads with different shapes. |
| `ex12_reject_refolded_display` | reject | reject | Error messages refold `s (s n)` to `ss n`. |
