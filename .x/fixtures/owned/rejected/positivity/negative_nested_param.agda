-- Pinned Agda 2.8.0 rejects this module with [NotStrictlyPositive].

module negative_nested_param where
open import Agda.Builtin.Nat using (zero; suc; _+_; _*_) renaming (Nat to ℕ)
open import Agda.Builtin.Bool using (Bool; true; false)
open import Agda.Builtin.Equality using (_≡_; refl)
data ⊥ : Set where

data Box (A : Set) : Set where
  box : A → Box A

data Bad : Set where
  bad : Box (Bad → ⊥) → Bad
