-- feature: termination_checking/structural_ordering
-- expect: reject
-- agda-error: [TerminationIssue]
-- `zero` is below the pattern `suc zero`, but the call itself repeats
-- without a decrease, and Agda keeps the least informative of the
-- composed calls.
module ch26_termination_checking.ex36_closed_argument_repeats where

open import Agda.Builtin.Nat

f : Nat → Nat → Nat
f zero y = zero
f (suc zero) y = f y zero
f (suc (suc x)) y = y
