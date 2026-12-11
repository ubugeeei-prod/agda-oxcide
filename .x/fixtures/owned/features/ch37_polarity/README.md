# ch37: Polarity annotations

Owned conformance cases for the Agda user manual page
[polarity](../../../git/agda/doc/user-manual/language/polarity.lagda.rst).
Each case runs as `agda --no-libraries -i .x/fixtures/owned/features <file>`
with its own `OPTIONS`. The agx status records `agx check` at the commit that
added the case. A reject case that agx accepts is a parity gap.

agx status: of 5 accept cases, agx accepts 0; of 9 reject cases, agx rejects 9.

- `ex01_polarity_annotations`: accept; agx rejects (not yet supported). Each polarity annotation allows the uses in its row of the table: `@++`, `@+`, `@-`, `@mixed` and `@unused`, and they compose.
- `ex02_composed_mixed`: reject; agx rejects. Passing a strictly positive argument through a mixed position is not strictly positive.
- `ex03_strictly_positive_domain`: reject; agx rejects. A strictly positive variable may not appear in the domain of a function type.
- `ex04_positive_odd_domain`: reject; agx rejects. A positive variable may only appear in an even number of nested domains.
- `ex05_negative_codomain`: reject; agx rejects. A negative variable may only appear in an odd number of nested domains.
- `ex06_unused_used`: reject; agx rejects. An unused variable may not appear at all.
- `ex07_unused_under_domain`: accept; agx rejects (not yet supported). A `@++` variable may appear syntactically to the left of an arrow as the argument of a function that does not use it.
- `ex08_fixpoint`: accept; agx rejects (not yet supported). The fixpoint of any strictly positive type former is definable: the positivity checker trusts the `@++` annotation on `F`.
- `ex09_fixpoint_unannotated`: reject; agx rejects. Without the annotation, `F` may use its argument negatively, and `Mu (λ A → A → ⊥)` would yield ⊥; the positivity checker rejects it.
- `ex10_fixpoint_negative_former`: reject; agx rejects. A negative former cannot be passed to `Mu`: the false proof via `Mu Not` fails because `Not` is not strictly positive.
- `ex11_dependent_codomain`: accept; agx rejects (not yet supported). The codomain of a pi type is unrestricted: `(@++ A : Set) → (A → A)` is a valid type.
- `ex12_match_on_annotated`: reject; agx rejects. Pattern matching is only supported on `@mixed` arguments.
- `ex13_checker_uses_annotations`: accept; agx rejects (not yet supported). Annotations help the positivity checker where it cannot infer polarity: `apply-pattern-match u id D` uses `D` strictly positively.
- `ex14_needs_polarity_option`: reject; agx rejects. Polarity annotations need the --polarity option.
