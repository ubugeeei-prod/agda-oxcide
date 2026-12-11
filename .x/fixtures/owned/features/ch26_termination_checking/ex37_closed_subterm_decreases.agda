-- feature: termination_checking/structural_ordering
-- expect: accept
-- `suc zero` is a part of the pattern `suc (suc zero)`.
module ch26_termination_checking.ex37_closed_subterm_decreases where

open import Agda.Builtin.Nat

f : Nat → Nat → Nat
f zero y = zero
f (suc zero) y = y
f (suc (suc zero)) y = f y (suc zero)
f (suc (suc (suc x))) y = y
