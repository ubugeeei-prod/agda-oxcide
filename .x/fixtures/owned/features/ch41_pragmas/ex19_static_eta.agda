{-# OPTIONS --guardedness #-}
-- feature: pragmas/index
-- expect: accept
-- STATIC and ETA from the index of pragmas, outside --safe.
module ch41_pragmas.ex19_static_eta where

open import Agda.Builtin.Nat

double : Nat → Nat
double n = n + n
{-# STATIC double #-}

record Conat : Set where
  coinductive
  field pred? : Conat

{-# ETA Conat #-}
