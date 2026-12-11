-- feature: mutualrecursion/forward declaration
-- expect: reject
-- agda-error: Unexpected type signature for parameter A
module ch11_mutualrecursion.ex07_reject_typed_parameters_definition where

-- The parameters in the definition part behave like left-hand side
-- variables and must not carry type signatures.

open import Agda.Builtin.Nat

data Vec (A : Set) : Nat → Set

data Vec (A : Set) where
  []   : Vec A zero
  _::_ : {n : Nat} → A → Vec A n → Vec A (suc n)
