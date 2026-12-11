{-# OPTIONS --termination-depth=2 #-}
-- feature: termination_checking/termination_depth
-- expect: accept
-- With depth 2, the checker sees that `f → g` decreases by two and
-- `g → f` increases by one, so the cycle decreases.
-- note: adapted from the Agda user manual (termination-checking), MIT license
module ch26_termination_checking.ex18_depth_two where

open import Agda.Builtin.Nat

f : Nat → Nat
g : Nat → Nat

f zero          = zero
f (suc zero)    = suc zero
f (suc (suc x)) = g x

g y = f (suc y)
