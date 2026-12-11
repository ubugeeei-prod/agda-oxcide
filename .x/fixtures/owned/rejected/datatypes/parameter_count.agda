-- Pinned Agda 2.8.0 rejects this module with [UnequalTerms].

module parameter_count where
open import Agda.Builtin.Nat using (zero; suc; _+_) renaming (Nat to ℕ)
open import Agda.Builtin.Bool using (Bool; true; false)
open import Agda.Builtin.Equality using (_≡_; refl)
data ⊥ : Set where

data D (A : Set) : Set where
  d : D
