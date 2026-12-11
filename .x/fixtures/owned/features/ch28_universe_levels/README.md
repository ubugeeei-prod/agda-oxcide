# ch28: Universe levels

Owned conformance cases for the Agda user manual page
[universe-levels](../../../git/agda/doc/user-manual/language/universe-levels.lagda.rst).
Each case runs as `agda --no-libraries -i .x/fixtures/owned/features <file>`
with its own `OPTIONS`. The agx status records `agx check` at the commit that
added the case. A reject case that agx accepts is a parity gap.

agx status: of 11 accept cases, agx accepts 6; of 12 reject cases, agx rejects 12.

- `ex01_polymorphic_list`: accept; agx accepts. A level-polymorphic `List` works at every universe level.
- `ex02_set_not_small`: reject; agx rejects. `Set : Set₁`, not `Set : Set`; the hierarchy prevents the paradox that follows from `Set : Set`.
- `ex03_russell_universe`: reject; agx rejects. A universe of all small types that is itself small is the start of Russell's paradox; a constructor taking `Set` cannot live in `Set`.
- `ex04_impredicative_bottom`: reject; agx rejects. Quantifying over all of `Set` lands in `Set₁`, so the impredicative encoding of ⊥ is not a small type.
- `ex05_level_join`: accept; agx accepts. `lzero`, `lsuc` and `_⊔_` are the level operations; a product of types at levels `n` and `m` lives at `n ⊔ m`.
- `ex06_level_join_too_small`: reject; agx rejects. Declaring the product at the left level only is too small when the right component is larger.
- `ex07_level_laws`: accept; agx accepts. Idempotence, associativity, commutativity, distributivity of `lsuc`, neutrality of `lzero` and subsumption all hold definitionally.
- `ex08_level_not_equal`: reject; agx rejects. Only the listed laws hold: `a ⊔ b` is not the same as `a` in general.
- `ex09_level_successor_distinct`: reject; agx rejects. `lsuc a` is never the same level as `a`.
- `ex10_quantifier_notation`: accept; agx accepts. `∀ {n m}` infers that `n` and `m` are levels from their use in `Set n`.
- `ex11_setomega`: accept; agx rejects (not yet supported). A type quantifying over all levels lives in `Setω`, the first sort of a second hierarchy `Setωᵢ : Setωᵢ₊₁`.
- `ex12_setomega_not_small`: reject; agx rejects. `(n : Level) → Set n` belongs to no `Set ℓ`.
- `ex13_setomega_not_self_typed`: reject; agx rejects. `Setω : Setω` would be inconsistent; it is rejected without --omega-in-omega.
- `ex14_level_name_is_bound`: accept; agx accepts. `Level` has no constructors to match on: `lzero` in a pattern is just a fresh variable, so the first clause matches every level.
- `ex15_member_level_too_big`: reject; agx rejects. A record with a field of type `Set ℓ` must live in `Set (lsuc ℓ)`.
- `ex16_member_level_fixed`: accept; agx accepts. The same record declared one level up is accepted.
- `ex17_typeintype`: accept; agx rejects (not yet supported). --type-in-type disables universe level checking for the whole file.
- `ex18_omegainomega`: accept; agx rejects (not yet supported). --omega-in-omega adds `Setω : Setω` but leaves other universe checks on.
- `ex19_omegainomega_keeps_checks`: reject; agx rejects. With --omega-in-omega, `Set : Set` is still rejected.
- `ex20_level_universe`: accept; agx rejects (not yet supported). With --level-universe, levels live in `LevelUniv` and may depend on other levels.
- `ex21_level_universe_from_nat`: reject; agx rejects. With --level-universe, a level cannot depend on a term that is not a level.
- `ex22_no_universe_check`: accept; agx rejects (not yet supported). NO_UNIVERSE_CHECK skips the check that constructor arguments fit in the data type's universe.
- `ex23_no_universe_check_other_checks`: reject; agx rejects. The pragma only skips the universe check; positivity is still checked.
