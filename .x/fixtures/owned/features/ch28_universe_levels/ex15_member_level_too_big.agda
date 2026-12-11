-- feature: universe_levels/polymorphism
-- expect: reject
-- agda-error: [ConstructorDoesNotFitInData]
-- A record with a field of type `Set ℓ` must live in `Set (lsuc ℓ)`.
module ch28_universe_levels.ex15_member_level_too_big where

open import Agda.Primitive

record Pointed (ℓ : Level) : Set ℓ where
  field
    Carrier : Set ℓ
    point   : Carrier
