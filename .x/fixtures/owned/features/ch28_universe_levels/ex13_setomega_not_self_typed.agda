-- feature: universe_levels/setomega
-- expect: reject
-- agda-error: Setω₁ != Setω
-- `Setω : Setω` would be inconsistent; it is rejected without
-- --omega-in-omega.
module ch28_universe_levels.ex13_setomega_not_self_typed where

open import Agda.Primitive

ω : Setω
ω = Setω
