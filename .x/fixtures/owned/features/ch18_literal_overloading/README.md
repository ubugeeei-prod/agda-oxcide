# Chapter 18: Literal overloading

Cases for the [literal overloading](../../../git/agda/doc/user-manual/language/literal-overloading.lagda.rst)
page of the Agda user manual, in the page's section order. Each case states
its expected Agda 2.8.0 outcome in its header.

| Case | Expect | agx | Shows |
| --- | --- | --- | --- |
| `ex01_fromnat_function` | accept | accept | `FROMNAT` bound to a plain function. |
| `ex02_number_class` | accept | reject: `open … {{...}}` unsupported | `fromNat` as a type class projection. |
| `ex03_constrained_literals` | accept | reject: ambiguous `Number` instances | `Agda.Builtin.FromNat` with per-literal constraints for `Fin`. |
| `ex04_reject_unsatisfied_constraint` | reject | reject, for a different reason (ambiguous instances) | An out-of-range `Fin` literal. |
| `ex05_renamed_fromnat` | accept | accept | A renamed unqualified `fromNat` still desugars. |
| `ex06_reject_fromnat_out_of_scope` | reject | reject | A qualified-only `fromNat` leaves literals as `Nat`. |
| `ex07_negative_literals` | accept | reject: no instance found for `⊤` | `FROMNEG` with `Agda.Builtin.FromNeg` and `Int`. |
| `ex08_reject_negative_constraint` | reject | reject, for a different reason (`⊤` instance) | A negative literal failing its constraint. |
| `ex09_string_literals` | accept | reject: ambiguous `IsString` instances | `FROMSTRING` with `Agda.Builtin.FromString`. |
| `ex10_reject_string_constraint` | reject | reject, for a different reason (`⊤` instance) | A string literal failing its constraint. |
| `ex11_reject_char_literal_overloading` | reject | reject, for a different reason (`⊤` instance) | Character literals are never overloaded. |
| `ex12_reject_overloaded_literal_match` | reject | reject, for a different reason (unreachable clause) | Literal patterns are not overloaded. |
