-- feature: irrelevance/dependent_functions
-- expect: reject
-- agda-error: Variable n is declared irrelevant, so it cannot be used here
-- In `.(x : A) → B[x]`, `x` must also be irrelevant in `B[x]`; a length
-- index is a relevant use.
module ch34_irrelevance.ex18_irrelevant_index where

open import Agda.Builtin.Nat

data Vec (A : Set) : Nat → Set where
  []  : Vec A zero
  _∷_ : {n : Nat} → A → Vec A n → Vec A (suc n)

postulate
  replicate : .(n : Nat) → Vec Nat n
