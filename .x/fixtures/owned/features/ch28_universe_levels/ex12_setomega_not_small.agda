-- feature: universe_levels/setomega
-- expect: reject
-- agda-error: Setω != Set₁
-- `(n : Level) → Set n` belongs to no `Set ℓ`.
module ch28_universe_levels.ex12_setomega_not_small where

open import Agda.Primitive

UnitType : Set₁
UnitType = (n : Level) → Set n
