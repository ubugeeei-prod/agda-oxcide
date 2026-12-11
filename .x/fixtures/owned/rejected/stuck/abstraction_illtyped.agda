-- Pinned Agda 2.8.0 rejects this module with [UnequalTerms].

module abstraction_illtyped where
open import Agda.Builtin.Nat using (zero; suc; _+_; _*_) renaming (Nat to ℕ)
open import Agda.Builtin.Bool using (Bool; true; false)
open import Agda.Builtin.Equality using (_≡_; refl)
data ⊥ : Set where

data T : ℕ → Set where
  t : (n : ℕ) → T n

f : (n : ℕ) (x : T n) → x ≡ t n
f n x with n
... | m = refl
