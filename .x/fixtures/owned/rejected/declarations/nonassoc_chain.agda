-- Pinned Agda 2.8.0 rejects this module with [NoParseForApplication].

module nonassoc_chain where
open import Agda.Builtin.Nat using (zero; suc; _+_; _*_) renaming (Nat to ℕ)
open import Agda.Builtin.Bool using (Bool; true; false)
open import Agda.Builtin.Equality using (_≡_; refl)
data ⊥ : Set where

_≈_ : ℕ → ℕ → Bool
x ≈ y = true
infix 4 _≈_

v : Bool
v = 1 ≈ 2 ≈ 3
