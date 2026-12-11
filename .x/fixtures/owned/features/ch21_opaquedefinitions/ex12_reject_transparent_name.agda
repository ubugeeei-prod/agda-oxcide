{-# OPTIONS -Werror #-}
-- feature: opaque_definitions/what_actually_unfolds
-- expect: reject
-- agda-error: The name double, mentioned by an unfolding clause, does not belong
module ch21_opaquedefinitions.ex12_reject_transparent_name where

-- Naming a definition that is not opaque in an `unfolding` clause has no
-- effect and warns; `-Werror` makes the warning fatal.

open import Agda.Builtin.Nat

double : Nat → Nat
double n = n + n

opaque
  unfolding double
  four : Nat
  four = double 2
