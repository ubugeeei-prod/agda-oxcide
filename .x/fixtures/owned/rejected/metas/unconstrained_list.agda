-- Pinned Agda 2.8.0 rejects this module with [UnsolvedMetaVariables].

module unconstrained_list where
open import Agda.Builtin.Nat using (zero; suc; _+_) renaming (Nat to ℕ)
open import Agda.Builtin.Bool using (Bool; true; false)
open import Agda.Builtin.Equality using (_≡_; refl)
open import Agda.Builtin.List
data ⊥ : Set where

empty : ℕ
empty = length′ []
  where
    length′ : {A : Set} → List A → ℕ
    length′ _ = 0
