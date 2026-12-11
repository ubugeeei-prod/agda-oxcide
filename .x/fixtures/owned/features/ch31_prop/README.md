# ch31: Prop

Owned conformance cases for the Agda user manual page
[prop](../../../git/agda/doc/user-manual/language/prop.lagda.rst).
Each case runs as `agda --no-libraries -i .x/fixtures/owned/features <file>`
with its own `OPTIONS`. The agx status records `agx check` at the commit that
added the case. A reject case that agx accepts is a parity gap.

agx status: of 10 accept cases, agx accepts 0; of 8 reject cases, agx rejects 8.

- `ex01_prop_types`: accept; agx rejects (not yet supported). Data and record types may be declared in `Prop`, the sort of definitionally proof-irrelevant propositions.
- `ex02_absurd_into_set`: accept; agx rejects (not yet supported). From a data type in Prop into Set, the only allowed match is the absurd pattern.
- `ex03_match_into_set`: reject; agx rejects. Matching on a Prop constructor to produce a Set would distinguish proofs that are definitionally equal, so `true ≡ false` would follow.
- `ex04_all_proofs_equal`: accept; agx rejects (not yet supported). All elements of a Prop are definitionally equal, so every application of `absurd` to some proof is the same.
- `ex05_recursive_relation`: accept; agx rejects (not yet supported). Prop-valued relations are best defined by recursion; their induction principle matches on the Nat arguments, not on the proof.
- `ex06_prop_fields`: accept; agx rejects (not yet supported). A record in Set may have fields in Prop; two records with equal Set fields are equal, whatever their proofs.
- `ex07_match_into_prop`: accept; agx rejects (not yet supported). When the target is itself a Prop, matching on Prop data is allowed.
- `ex08_hierarchy`: accept; agx rejects (not yet supported). `Prop ℓ : Set (lsuc ℓ)`, and the ω levels follow the same pattern.
- `ex09_prop_not_small`: reject; agx rejects. `Prop` lives in `Set₁`, not in `Set`; the hierarchy is predicative.
- `ex10_prop_not_self_typed`: reject; agx rejects. `Prop` is not an element of itself: a Prop record cannot have a field of type `Prop`.
- `ex11_polymorphic_prop`: accept; agx rejects (not yet supported). `Prop` supports universe polymorphism; a type quantifying over all levels lives in `Setω`.
- `ex12_polymorphic_not_propomega`: reject; agx rejects. `∀ {ℓ} → Prop (lsuc ℓ)` lives in `Setω`, not in `Propω`.
- `ex13_squash`: accept; agx rejects (not yet supported). A Prop data type may take arguments from `Set ℓ′` with `ℓ′ ≤ ℓ`; this gives the propositional squash and its eliminator into Prop.
- `ex14_unsquash`: reject; agx rejects. Recovering the element from a squash would make all elements of any type equal (they are equal as squashed proofs).
- `ex15_squash_too_large`: reject; agx rejects. A constructor argument from a higher universe than the Prop's level is rejected.
- `ex16_prop_equality`: accept; agx rejects (not yet supported). An equality type in Prop can be declared; it is useful for refuting impossible equations.
- `ex17_prop_equality_transport`: reject; agx rejects. Its eliminator into Set cannot be defined: matching on `refl` is restricted when the target is in Set.
- `ex18_needs_flag`: reject; agx rejects. `Prop` is only in scope with the --prop option; without it, Agda only suggests the qualified `Agda.Primitive.Prop`.
