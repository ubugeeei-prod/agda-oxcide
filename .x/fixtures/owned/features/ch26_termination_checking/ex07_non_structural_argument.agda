-- feature: termination_checking/structural_recursion
-- expect: reject
-- agda-error: [TerminationIssue]
-- The argument of the call is computed by a function; the checker does not
-- look through `pred`, even though it does decrease here.
module ch26_termination_checking.ex07_non_structural_argument where

open import Agda.Builtin.Nat

pred : Nat → Nat
pred zero    = zero
pred (suc n) = n

count : Nat → Nat
count zero    = zero
count (suc n) = suc (count (pred (suc n)))
