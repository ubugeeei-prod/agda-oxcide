-- Pinned Agda 2.8.0 rejects this module with [CoverageIssue].

module missing_suc where

open import Agda.Builtin.Nat

data Vec (A : Set) : Nat → Set where
  []  : Vec A zero
  _∷_ : {n : Nat} → A → Vec A n → Vec A (suc n)

head : {A : Set} {n : Nat} → Vec A n → A
head (x ∷ _) = x
