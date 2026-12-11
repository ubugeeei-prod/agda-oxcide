-- feature: termination_checking/reduce_nonrecursive_clause
-- expect: accept
-- `f (suc zero)` selects a clause that calls nothing.
module ch26_termination_checking.ex30_successor_selects_base_clause where

open import Agda.Builtin.Nat

f : Nat → Nat
f zero = 0
f (suc zero) = 0
f (suc (suc n)) = f (suc zero)
