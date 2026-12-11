-- Pinned Agda 2.8.0 rejects this module with [NotInScope].

module member_before_type where
open import Agda.Builtin.Nat using (zero; suc; _+_) renaming (Nat to ℕ)
open import Agda.Builtin.Bool using (Bool; true; false)
open import Agda.Builtin.Equality using (_≡_; refl)
data ⊥ : Set where

record R : Set₁ where
  field
    x : A
    A : Set
