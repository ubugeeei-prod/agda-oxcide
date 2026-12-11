# ch23: With-abstraction

Owned conformance cases for the Agda user manual page
[with-abstraction](../../../git/agda/doc/user-manual/language/with-abstraction.lagda.rst).
Each case runs as `agda --no-libraries -i .x/fixtures/owned/features <file>`
with its own `OPTIONS`. The agx status records `agx check` at the commit that
added the case. A reject case that agx accepts is a parity gap.

agx status: of 19 accept cases, agx accepts 15; of 10 reject cases, agx rejects 10.

- `ex01_filter_full_lhs`: accept; agx accepts. `with` matches on an intermediate result; each following clause repeats the left-hand side and adds the result after a vertical bar.
- `ex02_filter_ellipsis`: accept; agx accepts. When the original patterns are unchanged, `...` stands for them.
- `ex03_goal_generalised`: accept; agx accepts. The goal is generalised over the scrutinee, so matching on `p x` lets `filter p (x ∷ xs)` in the goal reduce in each branch.
- `ex04_argument_generalised`: accept; agx accepts. Argument types are generalised too: `h` changes type in each branch.
- `ex05_stale_argument_type`: reject; agx rejects. After abstracting `f n`, the argument `p` has type `w ≡ zero`, not `f n ≡ zero`; a checker that kept the stale type would accept this.
- `ex06_nested_explicit_lhs`: accept; agx accepts. With-abstractions nest; spelling out the left-hand side selects the outer abstraction.
- `ex07_nested_ellipsis_inner`: reject; agx rejects. `...` always belongs to the closest with-abstraction, regardless of indentation: the last clause repeats the inner `true` case, and the outer `true` case is missing.
- `ex08_simultaneous`: accept; agx accepts. Several terms may be abstracted at once, separated by vertical bars.
- `ex09_simultaneous_order`: accept; agx accepts. Later terms are generalised over earlier ones: the type of the commutativity proof mentions `a + b`, which is abstracted first, so matching it against `refl` rewrites the type of `t`.
- `ex10_simultaneous_wrong_order`: reject; agx rejects. With the terms flipped, the proof's type is not generalised, and matching `refl` on `a + b ≡ b + a` gets stuck.
- `ex11_lemma_abstracted`: accept; agx rejects (not yet supported). Only occurrences visible at abstraction time are generalised; adding the lemma to the abstraction generalises its type as well.
- `ex12_lemma_not_abstracted`: reject; agx rejects. Without the lemma in the abstraction, `q : P (suc fn)` no longer fits `lemma n : P (f n) → R`.
- `ex13_hidden_irrelevant`: accept; agx rejects (not yet supported). Abstracted terms may be hidden, instance or irrelevant, which lets us abstract irrelevant record fields (projected here with the unsafe --irrelevant-projections, as in the manual).
- `ex14_underscore_repetition`: accept; agx rejects (not yet supported). When `...` cannot be used, parent patterns may be repeated as `_` if their variables are not needed.
- `ex15_name_repetition`: accept; agx accepts. A parent pattern may also be replaced by a variable, bound to the value of the original pattern.
- `ex16_irrefutable`: accept; agx accepts. A pattern-matching `with p ← e` is allowed when the pattern is irrefutable; here the `zero` case is excluded by the proof argument.
- `ex17_irrefutable_refutable`: reject; agx rejects. Without the proof that `n` is not zero, `suc p ← n` is refutable and the missing case is reported.
- `ex18_irrefutable_deep`: accept; agx accepts. Irrefutable patterns may be deep, and may follow a `rewrite` that reshapes an index first.
- `ex19_lhs_binding`: accept; agx accepts. A left-hand side binding `using p ← e` unpacks a record without abstracting; its variables are in scope in later with-clauses.
- `ex20_rewriting`: accept; agx accepts. `rewrite eq` abstracts the left side of `eq` and matches `eq` against `refl`; a with-abstraction may follow it.
- `ex21_rewriting_needs_equation`: reject; agx rejects. `rewrite` needs a proof of an equation using the built-in equality type.
- `ex22_rewriting_wrong_direction`: reject; agx rejects. Rewriting replaces the left side of the equation by the right side; the symmetric equation leaves the goal unchanged here.
- `ex23_abstraction_equality`: accept; agx rejects (not yet supported). `with p ← e in eq` remembers the equation `e ≡ p`; it can be used later, for instance to rewrite a second stuck call.
- `ex24_case_alternative`: accept; agx accepts. Inside a right-hand side, a pattern lambda passed to `case_of_` replaces a with-abstraction; the dependent variant takes the motive explicitly.
- `ex25_termination_under_abstraction`: reject; agx rejects. The termination checker sees the generated helper, which receives only `n`; the call `fails [ n ]` is not seen as smaller than `fails [ suc n ]`.
- `ex26_termination_call_abstracted`: accept; agx accepts. Abstracting the recursive call up front (or a partial application of it) keeps it visible to the termination checker.
- `ex27_helper_translation`: accept; agx accepts. The generated helper's context is reordered so the scrutinee is typed; earlier abstracted terms are generalised in the types of later ones.
- `ex28_ill_typed_pair`: reject; agx rejects. Abstracting the first component of a dependent pair leaves `snd p` ill-typed in the generated helper's type.
- `ex29_ill_typed_index`: reject; agx rejects. Abstracting `n` from the goal `x ≡ t n` cannot also abstract it from the type of `x`; `refl` then fails to check.
