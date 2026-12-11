# Implicit arguments

Owned conformance cases for the Agda user manual page
[Implicit arguments](../../../git/agda/doc/user-manual/language/implicit-arguments.lagda.rst).
Each case states its expected Agda 2.8.0 outcome in its header.

- `ex01_underscore_placeholder` (accept): A term the type checker can work out may be replaced by `_`. Here the type argument of `id` follows from the second argument.
- `ex02_reject_unsolvable_underscore` (reject): If nothing determines the value of `_`, Agda reports an error.
- `ex03_implicit_function_space` (accept): In an implicit function space `{A : Set} → …` the argument is left out of applications and inferred.
- `ex04_explicit_implicit_argument` (accept): Curly braces give an implicit argument explicitly. Both applications of `subst` are the same term.
- `ex05_reject_braces_for_explicit` (reject): Braces can only supply an implicit argument; `id` takes its type argument explicitly.
- `ex06_trailing_insertion` (accept): Implicit arguments are also inserted at the end of an application when the expected type requires it.
- `ex07_left_hand_side_insertion` (accept): Implicit arguments are inserted eagerly in left-hand sides: `implicit` binds `{x} {y}` even though the clause does not mention them. Without a signature nothing is inserted, so `unsigned` keeps the hidden binders.
- `ex08_reject_hidden_lambda_after_insertion` (reject): Because the left-hand side already binds `{A}` by insertion, the right-hand side is checked against `A → A`, and a hidden lambda there is rejected.
- `ex09_implicit_lambda` (accept): A lambda can bind an implicit argument, turning an explicit type argument into an implicit one.
- `ex10_named_implicit_argument` (accept): An implicit argument can be given by name, skipping the ones before it.
- `ex11_reject_unknown_argument_name` (reject): A named argument must match the name of a hidden binder.
- `ex12_labelled_binding` (accept): `{A = X : Set}` separates the label `A`, used to give the argument by name, from the variable `X` bound in the rest of the type.
- `ex13_reject_shared_labelled_binding` (reject): Labelled bindings must appear by themselves: two of them cannot share one type annotation.
- `ex14_omitted_implicit_lambda` (accept): When a lambda is checked against an implicit function space, the implicit binder may be written or left out.
- `ex15_implicit_quantifier_notation` (accept): `∀` has implicit variants; their binder types may be omitted.
- `ex16_unnamed_implicit_argument` (accept): A hidden argument may be unnamed, as in `{head ≤ bound} → …`. Here it is solved by η-expansion because `zero ≤ zero` reduces to the unit type.
- `ex17_reject_unsolved_implicit` (reject): Implicit arguments are not guaranteed to be solvable. `size` never mentions `A` in its result, so nothing determines it.
- `ex18_tacticargument` (accept): `@(tactic t)` solves an omitted implicit argument by running the reflection tactic `t : Term → TC ⊤`.
- `ex19_tacticargument_dependencies` (accept): A tactic is an arbitrary term and may refer to earlier arguments.
- `ex20_reject_failing_tacticargument` (reject): If the tactic fails, the error it raises is reported at the use site.

## agx status

agx rejects all 7 rejected cases. It refuses 4 of the 13 accepted cases:
`ex12_labelled_binding`, `ex16_unnamed_implicit_argument`, `ex18_tacticargument`,
and `ex19_tacticargument_dependencies`.
