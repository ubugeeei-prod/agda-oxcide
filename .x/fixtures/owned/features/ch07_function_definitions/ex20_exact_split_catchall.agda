{-# OPTIONS --exact-split #-}
-- feature: function_definitions/exact split and CATCHALL
-- expect: accept
module ch07_function_definitions.ex20_exact_split_catchall where

-- Under --exact-split, a catch-all clause that does not hold
-- definitionally must be marked with the CATCHALL pragma.

open import Agda.Builtin.Bool
open import Agda.Builtin.Nat

equal : Nat → Nat → Bool
equal zero    zero    = true
equal (suc m) (suc n) = equal m n
{-# CATCHALL #-}
equal _       _       = false
