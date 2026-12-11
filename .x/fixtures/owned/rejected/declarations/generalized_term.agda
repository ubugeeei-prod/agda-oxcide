-- Pinned Agda 2.8.0 rejects this module with [GeneralizeNotSupportedHere].

module generalized_term where
open import Agda.Builtin.Nat using (zero; suc; _+_; _*_) renaming (Nat to ℕ)
open import Agda.Builtin.Bool using (Bool; true; false)
open import Agda.Builtin.Equality using (_≡_; refl)
data ⊥ : Set where

variable
  n : ℕ

data Vec : ℕ → Set where
  [] : Vec zero

wrong : ℕ
wrong = n
