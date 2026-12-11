-- Pinned Agda 2.8.0 rejects this module with [VariableIsIrrelevant].

module irrelevant_implicit where
open import Agda.Builtin.Nat using (zero; suc; _+_; _*_) renaming (Nat to ℕ)
open import Agda.Builtin.Bool using (Bool; true; false)
open import Agda.Builtin.Equality using (_≡_; refl)
open import Agda.Primitive
data ⊥ : Set where

data Vec : ℕ → Set where
  []  : Vec zero
  _∷_ : ∀ {n} → ℕ → Vec n → Vec (suc n)

len : .{n : ℕ} → Vec n → ℕ
len {n} _ = n
