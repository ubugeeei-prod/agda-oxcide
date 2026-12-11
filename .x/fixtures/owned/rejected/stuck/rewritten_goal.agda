-- Pinned Agda 2.8.0 rejects this module with [UnequalTerms].

module rewritten_goal where
open import Agda.Builtin.Nat using (zero; suc; _+_; _*_) renaming (Nat to ℕ)
open import Agda.Builtin.Bool using (Bool; true; false)
open import Agda.Builtin.Equality using (_≡_; refl)
data ⊥ : Set where

plus-zero : (n : ℕ) → n + 0 ≡ n
plus-zero zero = refl
plus-zero (suc n) rewrite plus-zero n = refl

wrong : (n : ℕ) → n + 0 ≡ suc n
wrong n rewrite plus-zero n = refl
