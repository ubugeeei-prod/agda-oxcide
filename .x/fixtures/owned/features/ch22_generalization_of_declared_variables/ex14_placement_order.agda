-- feature: generalization_of_declared_variables/placement_of_generalized_bindings
-- expect: accept
module ch22_generalization_of_declared_variables.ex14_placement_order where

-- Generalized bindings go to the front, in order of first mention, with
-- nested variables beside their parent: `{A.ℓ} {A} {n}`.

open import Agda.Primitive
open import Agda.Builtin.Nat

data Vec {ℓ} (A : Set ℓ) : Nat → Set ℓ where
  []  : Vec A 0
  _∷_ : ∀ {n} → A → Vec A n → Vec A (suc n)

variable
  ℓ : Level
  A : Set ℓ
  n : Nat

length : Vec A n → Nat
length {n = n} _ = n

positional : Nat
positional = length {lzero} {Nat} {0} []
