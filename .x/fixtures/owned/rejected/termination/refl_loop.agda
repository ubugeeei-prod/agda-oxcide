-- Pinned Agda 2.8.0 rejects this module with [TerminationIssue].

module refl_loop where
open import Agda.Builtin.Nat using (zero; suc; _+_; _*_) renaming (Nat to ℕ)
open import Agda.Builtin.Bool using (Bool; true; false)
open import Agda.Builtin.Equality using (_≡_; refl)
open import Agda.Primitive
data ⊥ : Set where

f : (n : ℕ) → n ≡ n → ℕ
f zero refl = zero
f (suc n) refl = f (suc n) refl
