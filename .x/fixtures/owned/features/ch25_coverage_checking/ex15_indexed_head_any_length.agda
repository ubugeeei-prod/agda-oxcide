-- feature: coverage_checking/indexed_types
-- expect: reject
-- agda-error: [CoverageIssue]
-- When the length is arbitrary, `[]` is possible and must be covered.
module ch25_coverage_checking.ex15_indexed_head_any_length where

open import Agda.Builtin.Nat

data Vec (A : Set) : Nat → Set where
  []  : Vec A 0
  _∷_ : ∀ {n} → A → Vec A n → Vec A (suc n)

head : ∀ {A m} → Vec A m → A
head (x ∷ xs) = x
