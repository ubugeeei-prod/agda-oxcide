{-# OPTIONS --omega-in-omega #-}
-- feature: universe_levels/omega_in_omega
-- expect: reject
-- agda-error: Set₁ != Set
-- With --omega-in-omega, `Set : Set` is still rejected.
module ch28_universe_levels.ex19_omegainomega_keeps_checks where

U : Set
U = Set
