-- feature: generalization_of_declared_variables/indexed_datatypes
-- expect: accept
-- note: adapted from the Agda user manual (generalization-of-declared-variables), MIT license
module ch22_generalization_of_declared_variables.ex16_indexed_datatypes where

-- A variable mentioned only in indices becomes an index; otherwise it
-- becomes a parameter. `All` gets parameter `A` and index `n`.

open import Agda.Builtin.Nat

data Vec (A : Set) : Nat → Set where
  []  : Vec A 0
  _∷_ : ∀ {n} → A → Vec A n → Vec A (suc n)

variable
  A : Set
  n : Nat
  x : A
  xs : Vec A n

data All (P : A → Set) : Vec A n → Set where
  []  : All P []
  _∷_ : P x → All P xs → All P (x ∷ xs)

-- The elaborated signature, stated explicitly.
sameType : {A : Set} (P : A → Set) → {n : Nat} → Vec A n → Set
sameType = All
