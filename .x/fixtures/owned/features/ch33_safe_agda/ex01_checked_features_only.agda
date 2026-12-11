{-# OPTIONS --safe #-}
-- feature: safe_agda/safe_flag
-- expect: accept
-- A module that uses only checked features is accepted under --safe.
module ch33_safe_agda.ex01_checked_features_only where

open import Agda.Builtin.Nat
open import Agda.Builtin.Equality

double : Nat → Nat
double zero    = zero
double (suc n) = suc (suc (double n))

double-two : double 2 ≡ 4
double-two = refl
