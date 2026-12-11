{-# OPTIONS --erasure #-}
-- feature: generalization_of_declared_variables/modalities
-- expect: reject
-- agda-error: Variable o is declared erased, so it cannot be used here
module ch22_generalization_of_declared_variables.ex22_reject_erased_generalizable_use where

-- The erased generalized argument cannot be used at run time.

open import Agda.Builtin.Nat

data Vec (A : Set) : Nat → Set where
  []  : Vec A 0
  _∷_ : ∀ {n} → A → Vec A n → Vec A (suc n)

variable
  @0 o : Nat

size : Vec Nat o → Nat
size {o = o} _ = o
