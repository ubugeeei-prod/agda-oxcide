-- Pinned Agda 2.8.0 rejects this module with [NotStrictlyPositive].

module negative_level where
open import Agda.Builtin.Nat using (zero; suc; _+_; _*_) renaming (Nat to ℕ)
open import Agda.Builtin.Bool using (Bool; true; false)
open import Agda.Builtin.Equality using (_≡_; refl)
data ⊥ : Set where

open import Agda.Primitive

data Bad (ℓ : Level) : Set ℓ where
  bad : (Bad ℓ → ⊥) → Bad ℓ
