{-# OPTIONS --rewriting #-}
-- feature: rewriting/general_shape
-- expect: accept
-- A rule may have a postulate as its head symbol; afterwards the
-- postulate computes.
module ch40_rewriting.ex04_postulated_head where

open import Agda.Builtin.Equality
open import Agda.Builtin.Equality.Rewrite
open import Agda.Builtin.Nat

postulate
  double   : Nat → Nat
  double-z : double zero ≡ zero
  double-s : (n : Nat) → double (suc n) ≡ suc (suc (double n))

{-# REWRITE double-z double-s #-}

double-two : double 2 ≡ 4
double-two = refl
