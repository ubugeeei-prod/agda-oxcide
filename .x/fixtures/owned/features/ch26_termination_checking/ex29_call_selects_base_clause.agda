-- feature: termination_checking/reduce_nonrecursive_clause
-- expect: accept
-- The call `f 0` selects the clause `f zero = 0`, which calls nothing, so
-- the checker replaces the call by that clause's right side.
module ch26_termination_checking.ex29_call_selects_base_clause where

open import Agda.Builtin.Nat

f : Nat → Nat
f zero = 0
f (suc zero) = 0
f (suc (suc n)) = f 0
