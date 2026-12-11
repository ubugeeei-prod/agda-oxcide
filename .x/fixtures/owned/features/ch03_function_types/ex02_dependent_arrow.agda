-- feature: function_types/dependent functions
-- expect: accept
module ch03_function_types.ex02_dependent_arrow where

-- In `(x : A) → B` the result type B may mention the bound variable x.

open import Agda.Builtin.Nat

data Vec (A : Set) : Nat → Set where
  []  : Vec A zero
  _∷_ : {n : Nat} → A → Vec A n → Vec A (suc n)

replicate : (A : Set) → (n : Nat) → (a : A) → Vec A n
replicate A zero    a = []
replicate A (suc n) a = a ∷ replicate A n a
