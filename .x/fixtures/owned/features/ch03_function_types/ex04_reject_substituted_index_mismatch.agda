-- feature: function_types/application
-- expect: reject
-- agda-error: 2 != 3 of type Nat
module ch03_function_types.ex04_reject_substituted_index_mismatch where

-- The result type depends on the argument: `zeros 2` has type `Vec 2`,
-- not `Vec 3`.

open import Agda.Builtin.Nat

data Vec : Nat → Set where
  []  : Vec zero
  _∷_ : {n : Nat} → Nat → Vec n → Vec (suc n)

zeros : (n : Nat) → Vec n
zeros zero    = []
zeros (suc n) = 0 ∷ zeros n

three-zeros : Vec 3
three-zeros = zeros 2
