-- Pinned Agda 2.8.0 rejects this module with [UnequalSorts].

module impredicative_hidden where
open import Agda.Builtin.Nat using (zero; suc; _+_; _*_) renaming (Nat to ℕ)
open import Agda.Builtin.Bool using (Bool; true; false)
open import Agda.Builtin.Equality using (_≡_; refl)
open import Agda.Primitive
data ⊥ : Set where

bad : Set
bad = {A : Set} → A
