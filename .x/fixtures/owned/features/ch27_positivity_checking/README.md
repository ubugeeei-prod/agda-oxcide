# ch27: Positivity checking

Owned conformance cases for the Agda user manual page
[positivity-checking](../../../git/agda/doc/user-manual/language/positivity-checking.lagda.rst).
Each case runs as `agda --no-libraries -i .x/fixtures/owned/features <file>`
with its own `OPTIONS`. The agx status records `agx check` at the commit that
added the case. A reject case that agx accepts is a parity gap.

agx status: of 12 accept cases, agx accepts 4; of 17 reject cases, agx rejects 16.

- `ex01_strictly_positive`: accept; agx accepts. A type may occur to the right of arrows in its constructors, including under a function argument (an infinitely branching tree).
- `ex02_negative_false_proof`: reject; agx rejects. The classic false proof: a type to the left of an arrow in its own constructor lets a non-terminating self-application inhabit ⊥.
- `ex03_positive_not_strict`: reject; agx rejects. A doubly negated occurrence is positive but not strictly positive; Agda requires strict positivity.
- `ex04_hidden_negative`: reject; agx rejects. An occurrence in the domain of an implicit function type is also negative.
- `ex05_through_definition`: reject; agx rejects. The checker looks through defined type formers: `Not Bad` unfolds to a negative occurrence.
- `ex06_through_parameter_positive`: accept; agx accepts. A type may occur as the argument of a strictly positive type former, such as the element type of a list (a rose tree).
- `ex07_through_parameter_negative`: reject; agx rejects. A type former that uses its parameter negatively makes any occurrence under it negative.
- `ex08_through_own_projection`: reject; agx rejects. A record whose field mentions the record negatively is rejected just like a data type.
- `ex09_through_wrapper`: reject; agx rejects. A record parameter used negatively in a field makes an occurrence in the record's argument negative.
- `ex10_under_list_negative`: reject; agx rejects. A negative occurrence stays negative when it is nested inside a strictly positive type former.
- `ex11_postulated_former`: reject; agx rejects. Without a polarity pragma, an argument of a postulated type former has unknown polarity, so a recursive occurrence there is rejected.
- `ex12_cycle_two_types`: reject; agx accepts **(wrong acceptance)**. Positivity is checked across a mutual block: `Even` occurs negatively in `Odd`, which occurs in `Even`.
- `ex13_cycle_through_fields`: reject; agx rejects. A negative cycle through a record and a data type in one mutual block yields ⊥ just like a direct one.
- `ex14_cycle_through_function`: reject; agx rejects. A function defined in the same mutual block as the data type is unfolded by the positivity checker.
- `ex15_induction_recursion`: accept; agx accepts. An inductive-recursive universe: `U` occurs only strictly positively, and the decoding function `El` may appear to the left of arrows.
- `ex16_index_occurrence`: accept; agx accepts. An indexed family may occur strictly positively as the parameter of another indexed family (a tree whose children form a vector).
- `ex17_skip_single_type`: accept; agx rejects (not yet supported). NO_POSITIVITY_CHECK before a data definition switches the check off, so even the classic false proof is accepted outside --safe.
- `ex18_skip_single_rec`: accept; agx rejects (not yet supported). NO_POSITIVITY_CHECK may also precede a record definition.
- `ex19_skip_inside_block`: accept; agx rejects (not yet supported). Inside an old-style `mutual` block, the pragma placed before any one data/record definition switches the check off for the whole block.
- `ex20_skip_before_block`: accept; agx rejects (not yet supported). The pragma may also precede the `mutual` keyword itself.
- `ex21_skip_forward_declared`: accept; agx rejects (not yet supported). In a block of forward declarations, the pragma may precede any one declaration or definition of a data/record type in the block.
- `ex22_skip_only_marked`: reject; agx rejects. The pragma covers only the definition (or block) it precedes; a later independent negative type is still checked.
- `ex23_skip_under_safe`: reject; agx rejects. The pragma is forbidden under --safe, so it cannot smuggle in ⊥.
- `ex24_polarity_pragma`: accept; agx rejects (not yet supported). A POLARITY pragma declares a postulated type former strictly positive, which lets it wrap a recursive occurrence.
- `ex25_polarity_kinds`: accept; agx rejects (not yet supported). Each of the five polarities `_ ++ + - *` may be given, one per argument, and fewer polarities than arguments is allowed.
- `ex26_polarity_negative`: reject; agx rejects. An argument declared negative (`-`) is treated as a negative occurrence.
- `ex27_polarity_false_proof`: accept; agx rejects (not yet supported). Polarity pragmas are trusted: with a postulated function space wrongly declared strictly positive, ⊥ becomes provable.
- `ex28_polarity_under_safe`: reject; agx rejects. POLARITY pragmas are not allowed in safe mode.
- `ex29_polarity_too_many`: reject; agx rejects. At most one polarity per argument of the postulate may be given.
