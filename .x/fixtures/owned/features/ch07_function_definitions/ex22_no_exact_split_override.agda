{-# OPTIONS --exact-split --no-exact-split #-}
-- feature: function_definitions/exact split and CATCHALL
-- expect: accept
module ch07_function_definitions.ex22_no_exact_split_override where

-- --no-exact-split overrides an earlier --exact-split, so `max` is
-- accepted again.

open import Agda.Builtin.Nat

max : Nat → Nat → Nat
max zero    n       = n
max m       zero    = m
max (suc m) (suc n) = suc (max m n)
