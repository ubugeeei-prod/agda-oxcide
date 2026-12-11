# ch24: Copatterns

Owned conformance cases for the Agda user manual page
[copatterns](../../../git/agda/doc/user-manual/language/copatterns.lagda.rst).
Each case runs as `agda --no-libraries -i .x/fixtures/owned/features <file>`
with its own `OPTIONS`. The agx status records `agx check` at the commit that
added the case. A reject case that agx accepts is a parity gap.

agx status: of 10 accept cases, agx accepts 8; of 5 reject cases, agx rejects 4.

- `ex01_enumeration`: accept; agx accepts. The record used by the following cases, defined here without copatterns, by a record expression.
- `ex02_copattern_definition`: accept; agx accepts. With copatterns, each field is defined by its own clauses, which may pattern match further; the result computes like the record expression.
- `ex03_function_arguments`: accept; agx accepts. A function returning a record repeats its arguments in each copattern clause.
- `ex04_mixed_patterns`: accept; agx accepts. Patterns on arguments and copatterns on fields mix freely.
- `ex05_projection_out_of_scope`: reject; agx rejects. The fields must be in scope to be used as copatterns.
- `ex06_qualified_projection`: accept; agx accepts. Qualified field names work as copatterns without opening the record.
- `ex07_postfix_projection`: accept; agx rejects (not yet supported). Copatterns may use postfix projection syntax `.field`, which needs no open, and pattern-matching lambdas may use it too.
- `ex08_missing_projection`: reject; agx rejects. Every field needs a clause.
- `ex09_dependent_fields`: accept; agx accepts. The type of a later field may depend on an earlier one; its copattern clause sees the earlier field's definition.
- `ex10_dependent_mismatch`: reject; agx rejects. The dependent field must agree with the earlier field's definition.
- `ex11_nested_copatterns`: accept; agx accepts. Copatterns nest: a field of a field is defined by applying both projections on the left.
- `ex12_stream`: accept; agx rejects (not yet supported). Copatterns define elements of coinductive records; a corecursive call directly under a projection is guarded.
- `ex13_stream_unguarded`: reject; agx rejects. Projecting out of the corecursive call is not productive.
- `ex14_eta_tuple_expression`: accept; agx accepts. With eta-equality, a copattern definition equals the corresponding record expression definitionally.
- `ex15_ambiguous_projection`: reject; agx accepts **(wrong acceptance)**. Opening a record value next to the opened record module overloads each field name; an application to a non-record argument is then ambiguous.
