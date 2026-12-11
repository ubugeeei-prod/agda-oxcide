# Chapter 21: Opaque definitions

Cases for the [opaque definitions](../../../git/agda/doc/user-manual/language/opaque-definitions.lagda.rst)
page of the Agda user manual, in the page's section order. Each case states
its expected Agda 2.8.0 outcome in its header.

agx does not support `opaque` blocks yet ("unsupported: abstract and
opaque blocks"; `-Werror` is unsupported too). It rejects every accept case,
and it rejects every reject case for that reason rather than the documented
one.

| Case | Expect | Shows |
| --- | --- | --- |
| `ex01_reduces_inside_block` | accept | Opaque definitions unfold inside their block. |
| `ex02_reject_reduction_outside` | reject | Outside, they behave like postulates. |
| `ex03_reject_block_without_clause` | reject | Another block unfolds nothing without a clause. |
| `ex04_clause_elsewhere` | accept | `unfolding ℤ` in another module (the manual's ring proof). |
| `ex05_block_names_unfold_together` | accept | Unfolding one name unfolds its whole block. |
| `ex06_transitive_clauses` | accept | Unfolding is transitive. |
| `ex07_nested_blocks` | accept | Nested blocks see and keep their parent block. |
| `ex08_multiple_clauses` | accept | Several clauses and several names per clause. |
| `ex09_clause_without_layout` | accept | Clauses open no layout block. |
| `ex10_reject_late_clause` | reject | A clause after definitions is a syntax error. |
| `ex11_reject_clause_outside_block` | reject | A clause outside a block is a syntax error. |
| `ex12_reject_transparent_name` | reject | Unfolding a transparent name warns (`-Werror`). |
| `ex13_reject_sealed_datatype` | reject | Only functions can be opaque (`-Werror`). |
| `ex14_reject_missing_signature` | reject | Opaque definitions need complete signatures. |
| `ex15_reject_unfold_inside_signature` | reject | Clauses do not apply to type signatures. |
| `ex16_lifted_type_alias` | accept | An alias whose type is a sort works around that. |
