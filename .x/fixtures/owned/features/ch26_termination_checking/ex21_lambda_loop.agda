-- feature: termination_checking/higher_order
-- expect: reject
-- agda-error: [TerminationIssue]
-- Hiding the recursive call under a lambda does not help.
module ch26_termination_checking.ex21_lambda_loop where

open import Agda.Builtin.Nat

data ⊥ : Set where

apply : (Nat → ⊥) → ⊥
apply k = k zero

run : Nat → ⊥
run n = apply (λ m → run (suc m))
