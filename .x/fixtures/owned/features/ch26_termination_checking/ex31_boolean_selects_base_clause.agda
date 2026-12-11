-- feature: termination_checking/reduce_nonrecursive_clause
-- expect: accept
-- `g false` selects the clause `g false = 0`.
module ch26_termination_checking.ex31_boolean_selects_base_clause where

open import Agda.Builtin.Nat

open import Agda.Builtin.Bool

g : Bool → Nat
g true = g false
g false = 0
