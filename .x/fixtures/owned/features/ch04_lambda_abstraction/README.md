# Lambda abstraction

Owned conformance cases for the Agda user manual page
[Lambda abstraction](../../../git/agda/doc/user-manual/language/lambda-abstraction.lagda.rst).
Each case states its expected Agda 2.8.0 outcome in its header.

- `ex01_lambda_expression` (accept): An anonymous function is written `\x → u` or `λ x → u`. Without a signature the binder's type is inferred from the body.
- `ex02_typed_and_untyped_binders` (accept): A lambda may bind several arguments, each with an optional type annotation. Both definitions have the same type.
- `ex03_reject_uninferable_binder` (reject): With neither a signature nor an annotation, nothing determines the type of the bound variable.
- `ex04_currying` (accept): A lambda with n arguments is a lambda returning a lambda with n - 1 arguments: functions are curried.
- `ex05_eta_equality` (accept): Every function is definitionally equal to its η-expansion.
- `ex06_alpha_equivalence` (accept): Lambdas that differ only in the names of their binders are equal.
- `ex07_reject_different_bodies` (reject): Renaming binders is harmless, but lambdas with different bodies are not definitionally equal.
- `ex08_implicit_lambda` (accept): Curly braces bind an implicit argument in a lambda. Without a signature the lambda's type is inferred as `{A : Set} → A → A`.
- `ex09_instanceargument_lambda` (accept): Double curly braces bind an instance argument in a lambda, which is then available to instance search in the body.
- `ex10_irrelevant_binder` (accept): A lambda binder may carry a modality. A dot marks it irrelevant.
- `ex11_reject_irrelevant_binder_used` (reject): An irrelevant binder cannot be used in a relevant position.
- `ex12_erased_binder` (accept): With --erasure, `@0` marks a lambda binder as erased at run time.
- `ex13_matching_lambda_braces` (accept): A pattern lambda lists clauses in braces separated by semicolons.
- `ex14_matching_lambda_block` (accept): `λ where` introduces an indented block of clauses. A single clause may follow `where` on the same line.
- `ex15_matching_lambda_records` (accept): Pattern lambdas can match on record constructors, including dependent pairs.
- `ex16_matching_lambda_copatterns` (accept): Pattern lambdas can define a record by copatterns, written as postfix projections.
- `ex17_reject_incomplete_matching_lambda` (reject): A pattern lambda is a function definition, so its clauses must cover every input.
- `ex18_reject_matching_lambda_local_block` (reject): Clauses of a pattern lambda cannot have their own `where` block.
- `ex19_reject_matching_lambda_withabstraction` (reject): Clauses of a pattern lambda cannot use `with` abstraction.
- `ex20_erased_matching_lambda` (accept): Writing `@0` or `@erased` before a pattern lambda makes the whole generated definition erased.
- `ex21_reject_matching_lambdas_generative` (reject): Each pattern lambda becomes a fresh function definition, so two pattern lambdas with the same clauses are not definitionally equal.
- `ex22_absurd_lambda` (accept): `λ ()` is a lambda whose only argument has no possible constructor.
- `ex23_absurd_lambda_braces_and_block` (accept): Braces and `where` are optional for absurd lambdas but still allowed.
- `ex24_absurd_lambda_extra_arguments` (accept): Ordinary binders may appear before the absurd pattern.
- `ex25_reject_absurd_lambda_inhabited` (reject): The absurd pattern is only accepted if every constructor is impossible.

## agx status

agx rejects all 8 rejected cases. It refuses 5 of the 17 accepted cases:
`ex01_lambda_expression`, `ex09_instanceargument_lambda`, `ex12_erased_binder`,
`ex16_matching_lambda_copatterns`, and `ex20_erased_matching_lambda`.
