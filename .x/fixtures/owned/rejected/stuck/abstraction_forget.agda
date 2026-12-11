-- Pinned Agda 2.8.0 rejects this module with [UnequalTerms].

module abstraction_forget where
open import Agda.Builtin.Nat using (zero; suc; _+_; _*_) renaming (Nat to ℕ)
open import Agda.Builtin.Bool using (Bool; true; false)
open import Agda.Builtin.Equality using (_≡_; refl)
data ⊥ : Set where

f : (n : ℕ) → n + 0 ≡ n + 0
f n with n + 0
... | zero = refl
... | suc m = refl

g : (b : Bool) → b ≡ true
g b with b
... | true = refl
... | false = refl
