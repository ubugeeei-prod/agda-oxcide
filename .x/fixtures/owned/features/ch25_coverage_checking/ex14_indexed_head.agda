-- feature: coverage_checking/indexed_types
-- expect: accept
-- `head` on a non-empty vector needs no case for `[]`: its index `0`
-- conflicts with `suc m`.
module ch25_coverage_checking.ex14_indexed_head where

open import Agda.Builtin.Nat

data Vec (A : Set) : Nat → Set where
  []  : Vec A 0
  _∷_ : ∀ {n} → A → Vec A n → Vec A (suc n)

head : ∀ {A m} → Vec A (suc m) → A
head (x ∷ xs) = x
