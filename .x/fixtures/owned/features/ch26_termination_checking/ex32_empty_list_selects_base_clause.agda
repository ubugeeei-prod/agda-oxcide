-- feature: termination_checking/reduce_nonrecursive_clause
-- expect: accept
-- `g []` selects the clause `g [] = 0`.
module ch26_termination_checking.ex32_empty_list_selects_base_clause where

open import Agda.Builtin.Nat

open import Agda.Builtin.List

g : List Nat → Nat
g [] = 0
g (x ∷ xs) = g []
