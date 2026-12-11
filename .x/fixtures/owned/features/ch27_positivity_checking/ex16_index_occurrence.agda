-- feature: positivity_checking/indices
-- expect: accept
-- An indexed family may occur strictly positively as the parameter of
-- another indexed family (a tree whose children form a vector).
module ch27_positivity_checking.ex16_index_occurrence where

open import Agda.Builtin.Nat

data Vec (A : Set) : Nat → Set where
  []  : Vec A zero
  _∷_ : {n : Nat} → A → Vec A n → Vec A (suc n)

data Tree : Nat → Set where
  leaf : Tree zero
  node : {n : Nat} → Vec (Tree n) 2 → Tree (suc n)
