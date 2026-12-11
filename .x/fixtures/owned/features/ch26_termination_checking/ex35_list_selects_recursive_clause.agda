-- feature: termination_checking/reduce_nonrecursive_clause
-- expect: reject
-- agda-error: [TerminationIssue]
-- `g (0 ∷ [])` selects the recursive clause again.
module ch26_termination_checking.ex35_list_selects_recursive_clause where

open import Agda.Builtin.Nat

open import Agda.Builtin.List

g : List Nat → Nat
g [] = 0
g (x ∷ xs) = g (0 ∷ [])
