-- Pinned Agda 2.8.0 rejects this module with [UnequalTerms].

module eta_function_wrong where
open import Agda.Builtin.Nat using (zero; suc; _+_; _*_) renaming (Nat to ℕ)
open import Agda.Builtin.Bool using (Bool; true; false)
open import Agda.Builtin.Equality using (_≡_; refl)
data ⊥ : Set where

wrong : (f : ℕ → ℕ) → f ≡ (λ x → f (suc x))
wrong f = refl
