-- Pinned Agda 2.8.0 rejects this module with [UnequalTerms].

module misspelled_case where
open import Agda.Builtin.Nat using (zero; suc; _+_; _*_) renaming (Nat to ℕ)
open import Agda.Builtin.Bool using (Bool; true; false)
open import Agda.Builtin.Equality using (_≡_; refl)
data ⊥ : Set where

f : Bool → ℕ
f true = 0
f flase = 1

g : f false ≡ 0
g = refl
