-- feature: termination_checking/reduce_nonrecursive_clause
-- expect: reject
-- agda-error: [TerminationIssue]
-- `f 3` selects the recursive clause again, and nothing decreases.
module ch26_termination_checking.ex34_literal_selects_recursive_clause where

open import Agda.Builtin.Nat

f : Nat → Nat
f zero = 0
f (suc zero) = 0
f (suc (suc zero)) = 0
f (suc (suc (suc n))) = f 3
