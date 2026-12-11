# ch34: Irrelevance

Owned conformance cases for the Agda user manual page
[irrelevance](../../../git/agda/doc/user-manual/language/irrelevance.lagda.rst).
Each case runs as `agda --no-libraries -i .x/fixtures/owned/features <file>`
with its own `OPTIONS`. The agx status records `agx check` at the commit that
added the case. A reject case that agx accepts is a parity gap.

agx status: of 8 accept cases, agx accepts 5; of 11 reject cases, agx rejects 10.

- `ex01_sorted_list_equal`: accept; agx accepts. Marking an embedded proof irrelevant makes lists with different proofs definitionally equal.
- `ex02_sorted_list_relevant`: reject; agx rejects. With a relevant proof argument, the two lists are not definitionally equal.
- `ex03_ignored_by_equality`: accept; agx accepts. Two applications of an unknown function differing only in an irrelevant argument are equal.
- `ex04_pass_irrelevant`: accept; agx accepts. An irrelevant argument may be passed on to another irrelevant position, and an irrelevant argument of an empty type can be refuted.
- `ex05_use_relevantly`: reject; agx rejects. An irrelevant variable cannot be used in a relevant position.
- `ex06_leak_false_proof`: reject; agx rejects. If an irrelevant argument could be returned, then `leak true` and `leak false` would be equal by irrelevance, proving true ≡ false.
- `ex07_dotted_result`: reject; agx rejects. The return type of a function cannot be marked irrelevant.
- `ex08_match_irrelevant`: reject; agx rejects. Pattern matching on an irrelevant argument would let the result depend on it.
- `ex09_match_irrelevant_pair`: reject; agx rejects. Matching an irrelevant record is rejected too: the second component's type would mention the irrelevant first component.
- `ex10_irrelevant_definitions`: accept; agx rejects (not yet supported). Functions and postulates declared with a dot are irrelevant; they may be used as arguments in irrelevant positions.
- `ex11_irrelevant_definition_used`: reject; agx accepts **(wrong acceptance)**. An irrelevant postulate can assume anything, so it must never be used relevantly; otherwise it would prove ⊥.
- `ex12_irrelevant_fields`: accept; agx accepts. Record fields may be irrelevant; a subset type carries an irrelevant membership certificate.
- `ex13_projection_needs_flag`: reject; agx rejects. Projections of irrelevant fields may only be used with the unsafe option --irrelevant-projections.
- `ex14_irrelevant_projections`: accept; agx rejects (not yet supported). With --irrelevant-projections, the projection exists and is itself irrelevant.
- `ex15_projection_used_relevantly`: reject; agx rejects. Even with the option, an irrelevant projection cannot be used in a relevant definition.
- `ex16_dependent_irrelevance`: accept; agx accepts. A dependent irrelevant function type gives the eliminator for Squash; every binder form may be dotted.
- `ex17_dependent_relevant_ih`: reject; agx rejects. With a relevant induction hypothesis, the irrelevant field cannot be passed to it.
- `ex18_irrelevant_index`: reject; agx rejects. In `.(x : A) → B[x]`, `x` must also be irrelevant in `B[x]`; a length index is a relevant use.
- `ex19_irrelevant_instances`: accept; agx rejects (not yet supported). Irrelevant instance arguments need not have a unique solution.
