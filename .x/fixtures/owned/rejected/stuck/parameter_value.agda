-- Pinned Agda 2.8.0 rejects this module with [UnequalTerms].

module parameter_value where
open import Agda.Builtin.Nat using (zero; suc; _+_; _*_) renaming (Nat to ℕ)
open import Agda.Builtin.Bool using (Bool; true; false)
open import Agda.Builtin.Equality using (_≡_; refl)
data ⊥ : Set where

module M (n : ℕ) where
  value : ℕ
  value = n

wrong : M.value 1 ≡ 2
wrong = refl
