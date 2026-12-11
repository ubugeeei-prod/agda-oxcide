-- Pinned Agda 2.8.0 rejects this module with [NotInScope].

module sealed_access where
open import Agda.Builtin.Nat using (zero; suc; _+_; _*_) renaming (Nat to ℕ)
open import Agda.Builtin.Bool using (Bool; true; false)
open import Agda.Builtin.Equality using (_≡_; refl)
data ⊥ : Set where

module Inner where
  private
    secret : ℕ
    secret = 1

leak : ℕ
leak = Inner.secret
