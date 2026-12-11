-- Pinned Agda 2.8.0 rejects this module with [UnequalTerms].

module catchall_wrong where
open import Agda.Builtin.Nat using (zero; suc; _+_; _*_) renaming (Nat to ℕ)
open import Agda.Builtin.Bool using (Bool; true; false)
open import Agda.Builtin.Equality using (_≡_; refl)
data ⊥ : Set where

f : ℕ → Bool
f zero = true
f _    = false

wrong : (n : ℕ) → f n ≡ false
wrong n = refl
