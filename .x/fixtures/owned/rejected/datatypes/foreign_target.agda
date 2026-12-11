-- Pinned Agda 2.8.0 rejects this module with [ShouldEndInApplicationOfTheDatatype].

module foreign_target where
open import Agda.Builtin.Nat using (zero; suc; _+_) renaming (Nat to ℕ)
open import Agda.Builtin.Bool using (Bool; true; false)
open import Agda.Builtin.Equality using (_≡_; refl)
data ⊥ : Set where

data E : Set where
data D : Set where
  d : E
