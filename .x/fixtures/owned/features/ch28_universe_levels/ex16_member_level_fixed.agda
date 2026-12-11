-- feature: universe_levels/polymorphism
-- expect: accept
-- The same record declared one level up is accepted.
module ch28_universe_levels.ex16_member_level_fixed where

open import Agda.Primitive

record Pointed (ℓ : Level) : Set (lsuc ℓ) where
  field
    Carrier : Set ℓ
    point   : Carrier
