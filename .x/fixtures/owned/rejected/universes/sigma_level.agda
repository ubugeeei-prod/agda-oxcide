-- Pinned Agda 2.8.0 rejects this module with [UnequalSorts].

module sigma_level where
open import Agda.Builtin.Nat using (zero; suc; _+_; _*_) renaming (Nat to ℕ)
open import Agda.Builtin.Bool using (Bool; true; false)
open import Agda.Builtin.Equality using (_≡_; refl)
open import Agda.Builtin.Sigma
open import Agda.Builtin.Unit
data ⊥ : Set where

Big : Set
Big = Σ Set (λ A → A)
