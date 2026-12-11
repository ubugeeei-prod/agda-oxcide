-- feature: termination_checking/with_functions
-- expect: reject
-- agda-error: [TerminationIssue]
-- A pair whose field equals the pattern is not below it, so the call on
-- that field does not decrease.
module ch26_termination_checking.ex26_pair_withclause_without_descent where

open import Agda.Builtin.Nat

data _×_ (A B : Set) : Set where
  _,_ : A → B → A × B

f : Nat → Nat
f zero = zero
f (suc n) with suc n , n
... | a , b = f a
