-- feature: termination_checking/structural_recursion
-- expect: reject
-- agda-error: [TerminationIssue]
-- Swapping the arguments in the call makes neither argument decrease
-- along the call cycle.
module ch26_termination_checking.ex06_swapped_arguments where

open import Agda.Builtin.Nat

data ⊥ : Set where

swap : Nat → Nat → ⊥
swap (suc n) m = swap m (suc n)
swap zero    m = swap m zero
