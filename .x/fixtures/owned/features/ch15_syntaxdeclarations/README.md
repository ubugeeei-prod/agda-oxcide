# Chapter 15: Syntax declarations

Cases for the [syntax declarations](../../../git/agda/doc/user-manual/language/syntax-declarations.lagda.rst)
page of the Agda user manual, in the page's section order. Each case states
its expected Agda 2.8.0 outcome in its header.

| Case | Expect | agx | Shows |
| --- | --- | --- | --- |
| `ex01_binding_notation` | accept | reject: two adjacent name parts unsupported | `[ x ∈ A ] × B` binds `x` in `B`. |
| `ex02_reject_binder_outside_body` | reject | reject, for a different reason (same notation limit) | The bound variable is not in scope in `A`. |
| `ex03_notation_fixity` | accept | reject: two adjacent name parts unsupported | A fixity declaration applies to the syntax. |
| `ex04_ordinary_notation` | accept | accept | Non-binding syntax with reordered holes. |
| `ex05_reject_operator_notation` | reject | **accept (parity gap)** | Operator names cannot have syntax. |
| `ex06_reject_nonlinear_notation` | reject | reject | A hole may not occur twice. |
| `ex07_reject_unused_hole` | reject | reject | Every hole must occur. |
| `ex08_implicit_hole` | accept | reject: implicit hole unsupported | Syntax may mention an implicit argument. |
| `ex09_reject_notation_section` | reject | **accept (parity gap)** | Syntax cannot be used as a section. |
| `ex10_reject_partial_notation` | reject | reject, for a different reason (same notation limit) | Syntax must be fully applied. |
| `ex11_reject_unknown_notation_name` | reject | reject, for a different reason (`-Werror` unsupported) | Syntax for an undeclared name warns. |
