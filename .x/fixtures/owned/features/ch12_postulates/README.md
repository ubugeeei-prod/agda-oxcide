# Postulates

Owned conformance cases for the Agda user manual page
[Postulates](../../../git/agda/doc/user-manual/language/postulates.lagda.rst).
Each case states its expected Agda 2.8.0 outcome in its header.

- `ex01_postulated_names` (accept): A postulate block declares names with types but no definitions. Several names may share one type.
- `ex02_postulated_assumptions_stuck` (accept): A postulated function has no definition, so applications of it do not compute, but they can still be used as terms.
- `ex03_reject_postulated_function_computing` (reject): Nothing makes a postulated function reduce, so this equation does not hold by `refl`.
- `ex04_reject_definition_inside_block` (reject): A postulate block holds only type signatures, not definitions.
- `ex05_hidden_and_instances_inside_block` (accept): Postulate blocks can contain `instance` and `private` declarations.
- `ex06_inconsistent_assumption` (accept): Nothing stops a postulate from inhabiting the empty type, after which every type is inhabited.
- `ex07_reject_assumption_under_safe` (reject): Postulates are forbidden in Safe Agda.
- `ex08_parameterised_assumptions` (accept): The preferable way to work with assumptions is a module parameterised by them; this is accepted even under --safe.
- `ex09_postulated_builtin` (accept): Some built-ins, such as characters, are introduced as a postulate and then given meaning by a BUILTIN pragma, which enables their literals.
- `ex10_local_assumption` (accept): Postulates are declarations, so they can appear wherever declarations are allowed, for example in a where-block. Its type may be `_`.

## agx status

agx rejects all 3 rejected cases. It refuses 3 of the 7 accepted cases: `ex05_hidden_and_instances_inside_block`, `ex09_postulated_builtin`, `ex10_local_assumption`.
