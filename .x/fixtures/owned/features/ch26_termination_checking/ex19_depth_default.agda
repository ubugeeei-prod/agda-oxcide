-- feature: termination_checking/termination_depth
-- expect: reject
-- agda-error: [TerminationIssue]
-- At the default depth 1, the same pair is rejected: the increase in
-- `g → f` is not bounded.
module ch26_termination_checking.ex19_depth_default where

open import Agda.Builtin.Nat

f : Nat → Nat
g : Nat → Nat

f zero          = zero
f (suc zero)    = suc zero
f (suc (suc x)) = g x

g y = f (suc y)
