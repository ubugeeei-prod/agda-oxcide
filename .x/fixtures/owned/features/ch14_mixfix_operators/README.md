# Chapter 14: Mixfix operators

Cases for the [mixfix operators](../../../git/agda/doc/user-manual/language/mixfix-operators.lagda.rst)
page of the Agda user manual, in the page's section order. Each case states
its expected Agda 2.8.0 outcome in its header.

| Case | Expect | agx | Shows |
| --- | --- | --- | --- |
| `ex01_binary_operators` | accept | accept | Infix operators defined and applied in both forms. |
| `ex02_mixfix_application` | accept | accept | `if_then_else_` in mixfix and full-name form. |
| `ex03_operator_sections` | accept | reject: section `if x then_else_` not in scope | All six sections of `if_then_else_` and binary sections. |
| `ex04_operator_constructors` | accept | accept | Operator constructors in types and patterns. |
| `ex05_prefix_postfix_closed` | accept | accept | Prefix, postfix, and closed operators. |
| `ex06_reject_incomplete_mixfix` | reject | reject | A mixfix use missing a name part. |
| `ex07_higher_precedence` | accept | accept | A higher level binds tighter. |
| `ex08_lower_precedence` | accept | accept | A lower level binds looser. |
| `ex09_fractional_negative_levels` | accept | accept | Negative and fractional levels. |
| `ex10_arrow_below_all_levels` | accept | accept | `→` binds looser than any declared level. |
| `ex11_fixity_on_rename` | accept | accept | A renaming assigns a fixity to the new name only. |
| `ex12_right_associative` | accept | accept | `infixr` chains group to the right. |
| `ex13_left_associative` | accept | accept | `infixl` chains group to the left; fixity before definition. |
| `ex14_reject_default_fixity_chain` | reject | reject | The default fixity is non-associative. |
| `ex15_reject_nonassociative_chain` | reject | reject | `infix` operators do not chain. |
| `ex16_reject_mixed_associativity` | reject | reject | `infixl` and `infixr` at one level do not mix. |
| `ex17_reject_conflicting_fixities` | reject | **accept (parity gap)** | One operator, two fixity declarations. |
| `ex18_fixity_scope` | accept | accept | Fixity applies before its declaration and travels with `open`. |
| `ex19_reject_telescope_operator_chain` | reject | reject | Telescope-bound operators have the default fixity. |
| `ex20_telescope_fixity_workaround` | accept | reject: `let` in a module telescope is unsupported | The `(let infixl 5 _+_; _+_ = _+_)` workaround. |
