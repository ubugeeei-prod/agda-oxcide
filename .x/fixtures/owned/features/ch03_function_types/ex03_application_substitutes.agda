-- feature: function_types/application
-- expect: accept
module ch03_function_types.ex03_application_substitutes where

-- Applying `f : (x : A) → B` to `a : A` gives a term of type B[x := a]:
-- here `zeros 2 : Vec 2`.

open import Agda.Builtin.Nat

data Vec : Nat → Set where
  []  : Vec zero
  _∷_ : {n : Nat} → Nat → Vec n → Vec (suc n)

zeros : (n : Nat) → Vec n
zeros zero    = []
zeros (suc n) = 0 ∷ zeros n

two-zeros : Vec 2
two-zeros = zeros 2
