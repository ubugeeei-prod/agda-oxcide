{-# OPTIONS --safe --omega-in-omega #-}
-- feature: safe_agda/omega_in_omega
-- expect: reject
-- agda-error: --omega-in-omega
-- --omega-in-omega collapses the hierarchy above Setω.
module ch33_safe_agda.ex08_omegainomega where

open import Agda.Primitive

U : Setω
U = Setω
