-- feature: termination_checking/with_functions
-- expect: accept
-- A with-pattern can take a field of a constructor application. The pair
-- `n , n` is at most `suc n`, so its field `a` is below `suc n`.
module ch26_termination_checking.ex25_pair_fields_under_withclause where

open import Agda.Builtin.Nat

data _×_ (A B : Set) : Set where
  _,_ : A → B → A × B

f : Nat → Nat
f zero = zero
f (suc n) with n , n
... | a , b = f a
