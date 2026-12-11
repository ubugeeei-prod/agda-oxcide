-- feature: termination_checking/structural_ordering
-- expect: accept
-- The first argument grows by one and the second shrinks by two; every
-- second call decreases both.
module ch26_termination_checking.ex38_increase_then_decrease where

open import Agda.Builtin.Nat

f : Nat → Nat → Nat
f zero y = zero
f (suc zero) y = y
f (suc (suc x)) y = f (suc y) x
