-- Pinned Agda 2.8.0 rejects this module with [ClashingDefinition].

module duplicate_definition where
open import Agda.Builtin.Nat using (zero; suc; _+_; _*_) renaming (Nat to ℕ)
open import Agda.Builtin.Bool using (Bool; true; false)
open import Agda.Builtin.Equality using (_≡_; refl)
data ⊥ : Set where

x : ℕ
x = 0

x : ℕ
x = 1
