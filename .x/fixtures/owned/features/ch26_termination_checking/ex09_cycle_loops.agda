-- feature: termination_checking/mutual_recursion
-- expect: reject
-- agda-error: [TerminationIssue]
-- A cycle through two definitions that never decreases is rejected.
module ch26_termination_checking.ex09_cycle_loops where

open import Agda.Builtin.Nat

data ⊥ : Set where

ping : Nat → ⊥
pong : Nat → ⊥

ping n = pong (suc n)
pong (suc n) = ping (suc n)
pong zero    = ping zero
