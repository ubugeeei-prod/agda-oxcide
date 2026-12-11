{-# OPTIONS --erasure #-}
-- feature: generalization_of_declared_variables/modalities
-- expect: accept
module ch22_generalization_of_declared_variables.ex21_erased_generalizable where

-- A variable declared with a modality, here `@0`, is generalized with
-- that modality.

open import Agda.Builtin.Nat

data Vec (A : Set) : Nat → Set where
  []  : Vec A 0
  _∷_ : ∀ {n} → A → Vec A n → Vec A (suc n)

variable
  @0 o : Nat

count : Vec Nat o → Nat
count []       = 0
count (_ ∷ xs) = suc (count xs)

erasedType : {@0 k : Nat} → Vec Nat k → Nat
erasedType = count
