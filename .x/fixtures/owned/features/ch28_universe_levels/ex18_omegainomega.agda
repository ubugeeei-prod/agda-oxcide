{-# OPTIONS --omega-in-omega #-}
-- feature: universe_levels/omega_in_omega
-- expect: accept
-- --omega-in-omega adds `Setω : Setω` but leaves other universe checks on.
module ch28_universe_levels.ex18_omegainomega where

open import Agda.Primitive

ω : Setω
ω = Setω
