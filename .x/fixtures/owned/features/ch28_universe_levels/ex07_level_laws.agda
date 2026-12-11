-- feature: universe_levels/intrinsic_properties
-- expect: accept
-- Idempotence, associativity, commutativity, distributivity of `lsuc`,
-- neutrality of `lzero` and subsumption all hold definitionally.
module ch28_universe_levels.ex07_level_laws where

open import Agda.Primitive

module _ {F : (l : Level) → Set l} {a b c : Level} where
  idem : F (a ⊔ a) → F a
  idem x = x

  assoc : F ((a ⊔ b) ⊔ c) → F (a ⊔ (b ⊔ c))
  assoc x = x

  comm : F (a ⊔ b) → F (b ⊔ a)
  comm x = x

  distrib : F (lsuc (a ⊔ b)) → F (lsuc a ⊔ lsuc b)
  distrib x = x

  neutral : F (a ⊔ lzero) → F a
  neutral x = x

  subsume : F (a ⊔ lsuc a) → F (lsuc a)
  subsume x = x

  subsume₂ : F (a ⊔ lsuc (lsuc a)) → F (lsuc (lsuc a))
  subsume₂ x = x
