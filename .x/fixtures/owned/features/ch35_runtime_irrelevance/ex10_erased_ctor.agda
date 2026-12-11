{-# OPTIONS --erasure #-}
-- feature: runtime_irrelevance/erased_constructors
-- expect: accept
-- A constructor may be erased; a clause matching it is checked in
-- compile-time mode, so it may use erased names.
module ch35_runtime_irrelevance.ex10_erased_ctor where

open import Agda.Builtin.Nat

data Tagged : Set where
  live    : Nat → Tagged
  @0 dead : Nat → Tagged

@0 ghost : Nat
ghost = 7

value : Tagged → Nat
value (live n) = n
value (dead n) = ghost
