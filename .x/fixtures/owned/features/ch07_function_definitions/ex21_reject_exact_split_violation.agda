{-# OPTIONS --exact-split -Werror #-}
-- feature: function_definitions/exact split and CATCHALL
-- expect: reject
-- agda-error: Exact splitting is enabled, but the following clause could not be
module ch07_function_definitions.ex21_reject_exact_split_violation where

-- Under --exact-split, the unmarked non-definitional clause of `max` is
-- flagged.

open import Agda.Builtin.Nat

max : Nat → Nat → Nat
max zero    n       = n
max m       zero    = m
max (suc m) (suc n) = suc (max m n)
