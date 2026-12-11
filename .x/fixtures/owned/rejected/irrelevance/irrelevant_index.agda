-- Pinned Agda 2.8.0 rejects this module with [VariableIsIrrelevant].

module irrelevant_index where
open import Agda.Builtin.Nat using (zero; suc; _+_) renaming (Nat to ℕ)
open import Agda.Builtin.Bool using (Bool; true; false)
open import Agda.Builtin.Equality using (_≡_; refl)
open import Agda.Builtin.List
data ⊥ : Set where

f : .(n : ℕ) → {m : ℕ} → n ≡ m → ℕ
f n p = 0
