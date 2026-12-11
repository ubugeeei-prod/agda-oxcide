# Telescopes

Owned conformance cases for the Agda user manual page
[Telescopes](../../../git/agda/doc/user-manual/language/telescopes.lagda.rst).
Each case states its expected Agda 2.8.0 outcome in its header.

- `ex01_dependent_bindings` (accept): A telescope is a sequence of typed bindings in which each type may depend on the variables bound before it.
- `ex02_shared_annotation` (accept): Adjacent variables of the same type can share one annotation.
- `ex03_reject_binding_out_of_order` (reject): A binding may only depend on the bindings to its left.
- `ex04_declaration_telescopes` (accept): Telescopes appear in function types and in the parameters of data types, record types, and modules.
- `ex05_untyped_parameters` (accept): Data, record, and module parameters may omit their types, which are then inferred as if written `_`.
- `ex06_untyped_quantifier_bindings` (accept): In a function type, binding types may be omitted when the telescope starts with `∀` (or `forall`).
- `ex07_reject_untyped_function_bindings` (reject): Without `∀`, bare names in a function type are read as expressions, not as binders.
- `ex08_destructuring_parameter` (accept): A binding of record type can be taken apart by a pattern.
- `ex09_reject_destructuring_datatype` (reject): Only record types can be taken apart in a binding; a pair defined as a data type cannot.
- `ex10_hidden_and_instanceargument_bindings` (accept): Bindings in a telescope may be implicit or instance arguments.
- `ex11_irrelevant_binding` (accept): Bindings may carry a modality; here the proof argument is irrelevant.
- `ex12_irrefutable_binding_type` (accept): An irrefutable pattern in a function type names the components of a pair, so the result type can mention the first component.
- `ex13_irrefutable_binding_lambda` (accept): Lambda binders accept irrefutable patterns too.
- `ex14_named_irrefutable_binding` (accept): An as-pattern names the whole argument while also taking it apart. This states η-equality for pairs.
- `ex15_letbinding_function_telescope` (accept): A parenthesised `let` without `in` may appear in the telescope of a function type.
- `ex16_letbinding_scope_over_body` (accept): A `let` in a module telescope is in scope in the whole module.
- `ex17_reject_letbinding_datatype_telescope` (reject): Data and record telescopes cannot contain `let` bindings.
- `ex18_letbinding_destructuring` (accept): Any valid let binding may appear in a telescope, including one that matches on a record.
- `ex19_opening_inside_telescope` (accept): A module can be opened in a telescope, with `let open` or just `open`.

## agx status

agx rejects all 4 rejected cases. It refuses 1 of the 15 accepted cases:
`ex16_letbinding_scope_over_body`.
