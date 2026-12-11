-- Pinned Agda 2.8.0 rejects this module with [ShouldBeRecordPattern].

module pair_binding where
open import Agda.Builtin.Nat using (zero; suc; _+_; _*_) renaming (Nat to ℕ)
open import Agda.Builtin.Bool using (Bool; true; false)
open import Agda.Builtin.Equality using (_≡_; refl)
open import Agda.Builtin.Sigma
data ⊥ : Set where

data Pair : Set where
  pair : ℕ → ℕ → Pair
  none : Pair

first : Pair → ℕ
first p = let pair a b = p in a
