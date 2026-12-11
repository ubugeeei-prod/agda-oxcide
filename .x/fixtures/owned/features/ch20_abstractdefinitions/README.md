# Chapter 20: Abstract definitions

Cases for the [abstract definitions](../../../git/agda/doc/user-manual/language/abstract-definitions.lagda.rst)
page of the Agda user manual, in the page's section order. Each case states
its expected Agda 2.8.0 outcome in its header.

agx does not support `abstract` blocks yet ("unsupported: abstract and
opaque blocks"). It rejects every accept case, and it rejects every reject
case for that reason rather than the documented one.

| Case | Expect | Shows |
| --- | --- | --- |
| `ex01_reduces_inside_block` | accept | Abstract definitions reduce inside their block. |
| `ex02_reject_reduction_outside` | reject | Outside, they behave like postulates. |
| `ex03_reject_hidden_datatype_constructors` | reject | Abstract data types hide their constructors. |
| `ex04_reject_hidden_recordtype_constructors` | reject | Abstract records hide their constructor. |
| `ex05_reject_hidden_recordtype_fields` | reject | Projections from abstract records do not compute. |
| `ex06_reject_useless_block` | reject | `abstract` around a postulate warns (`-Werror`). |
| `ex07_reject_missing_signature` | reject | Abstract definitions need complete signatures. |
| `ex08_integer_representation` | accept | The manual's integers with a hidden representation. |
| `ex09_reject_representation_inside_signature` | reject | Abstract types do not unfold in signatures. |
| `ex10_hidden_projection_aliases` | accept | Private abstract aliases for projections. |
| `ex11_child_sees_parent` | accept | Child modules see through the parent's definitions. |
| `ex12_reject_parent_sees_child` | reject | Parents do not see into children. |
| `ex13_reject_sibling_modules` | reject | Siblings do not see into each other. |
| `ex14_anonymous_modules_share_scope` | accept | Anonymous modules share abstract scope. |
| `ex15_block_stops_at_modules` | accept | `abstract` does not reach into modules. |
| `ex16_whereblocks_sealed` | accept | `where` helpers are abstract and see through uncles. |
| `ex17_reject_whereblock_helper_outside` | reject | `where` helpers do not reduce outside. |
