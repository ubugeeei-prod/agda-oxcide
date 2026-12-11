-- feature: generalization_of_declared_variables/overview
-- expect: accept
-- note: adapted from the Agda user manual (generalization-of-declared-variables), MIT license
module ch22_generalization_of_declared_variables.ex01_generalized_parameters where

-- Variables declared in a `variable` block are bound automatically: `ℓ`
-- becomes a hidden parameter of `Vec`, and `n` a hidden argument of `_∷_`.

open import Agda.Primitive
open import Agda.Builtin.Nat

variable
  ℓ : Level
  n m : Nat

data Vec (A : Set ℓ) : Nat → Set ℓ where
  []  : Vec A 0
  _∷_ : A → Vec A n → Vec A (suc n)

-- The inserted bindings can be given explicitly by name.
explicitly : Vec {lzero} Nat 1
explicitly = _∷_ {n = 0} 7 []
