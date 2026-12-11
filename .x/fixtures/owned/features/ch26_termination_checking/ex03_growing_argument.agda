-- feature: termination_checking/primitive_recursion
-- expect: reject
-- agda-error: [TerminationIssue]
-- A recursive call on a larger argument is not structural recursion.
module ch26_termination_checking.ex03_growing_argument where

open import Agda.Builtin.Nat

data ⊥ : Set where

up : Nat → ⊥
up n = up (suc n)

absurd : ⊥
absurd = up zero
