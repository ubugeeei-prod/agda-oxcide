-- feature: datatypes/indexed datatypes
-- expect: accept
module ch08_datatypes.ex12_general_form_universe_level where

-- The general form allows parameters, indices, and a universe level for
-- the datatype's sort.

open import Agda.Primitive
open import Agda.Builtin.Nat

data Vec {ℓ : Level} (A : Set ℓ) : Nat → Set ℓ where
  []  : Vec A zero
  _∷_ : {n : Nat} → A → Vec A n → Vec A (suc n)

sets : Vec Set 2
sets = Nat ∷ (Nat ∷ [])
