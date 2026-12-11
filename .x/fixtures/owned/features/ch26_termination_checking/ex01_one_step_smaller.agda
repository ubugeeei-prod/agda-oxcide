-- feature: termination_checking/primitive_recursion
-- expect: accept
-- Each recursive call removes exactly one constructor from an argument.
module ch26_termination_checking.ex01_one_step_smaller where

open import Agda.Builtin.Bool
open import Agda.Builtin.Nat

plus : Nat → Nat → Nat
plus zero    m = m
plus (suc n) m = suc (plus n m)

equal : Nat → Nat → Bool
equal zero    zero    = true
equal zero    (suc m) = false
equal (suc n) zero    = false
equal (suc n) (suc m) = equal n m
