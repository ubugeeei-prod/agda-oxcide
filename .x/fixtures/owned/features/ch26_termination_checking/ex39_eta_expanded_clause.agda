-- feature: termination_checking/eta_expanded_clause
-- expect: accept
-- The clause `f x = g x` is checked as `f x y = g x y`, so the call back
-- from `g` decreases its second parameter.
module ch26_termination_checking.ex39_eta_expanded_clause where

open import Agda.Builtin.Nat

mutual
  f : Nat → Nat → Nat
  f x = g x

  g : Nat → Nat → Nat
  g x zero = zero
  g x (suc y) = f x y
