-- feature: generalization_of_declared_variables/overview
-- expect: reject
-- agda-error: Not in scope
module ch22_generalization_of_declared_variables.ex02_reject_undeclared_name where

-- Only variables declared in a `variable` block are generalized; any other
-- free name in a signature is simply out of scope.

open import Agda.Builtin.Nat

data Vec (A : Set) : Nat → Set where
  []  : Vec A 0
  _∷_ : A → Vec A k → Vec A (suc k)
