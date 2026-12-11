-- feature: universe_levels/setomega
-- expect: accept
-- A type quantifying over all levels lives in `Setω`, the first sort of a
-- second hierarchy `Setωᵢ : Setωᵢ₊₁`.
-- note: adapted from the Agda user manual (universe-levels), MIT license
module ch28_universe_levels.ex11_setomega where

open import Agda.Primitive

data Unit (n : Level) : Set n where
  <> : Unit n

UnitType : Setω
UnitType = (n : Level) → Set n

unit-type : UnitType
unit-type = Unit

ω : Setω₁
ω = Setω

ω₁ : Setω₂
ω₁ = Setω₁
