-- Pinned Agda 2.8.0 rejects this module with [UnsolvedMetaVariables].

module missing_value where
open import Agda.Builtin.Nat using (zero; suc; _+_; _*_) renaming (Nat to ℕ)
open import Agda.Builtin.Bool using (Bool; true; false)
open import Agda.Builtin.Equality using (_≡_; refl)
open import Agda.Builtin.Sigma
open import Agda.Builtin.Unit
data ⊥ : Set where

record Pair : Set where
  field
    first second : ℕ

p : Pair
p = record { first = 0 }
