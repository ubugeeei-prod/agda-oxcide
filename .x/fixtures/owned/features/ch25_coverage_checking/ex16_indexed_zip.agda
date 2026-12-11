-- feature: coverage_checking/indexed_types
-- expect: accept
-- Two vectors of the same length need no mixed `[]`/`_∷_` cases.
module ch25_coverage_checking.ex16_indexed_zip where

open import Agda.Builtin.Nat

data Vec (A : Set) : Nat → Set where
  []  : Vec A 0
  _∷_ : ∀ {n} → A → Vec A n → Vec A (suc n)

zipWith : ∀ {A B C m} → (A → B → C) → Vec A m → Vec B m → Vec C m
zipWith f []       []       = []
zipWith f (x ∷ xs) (y ∷ ys) = f x y ∷ zipWith f xs ys
