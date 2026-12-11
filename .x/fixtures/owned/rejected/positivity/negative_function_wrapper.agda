-- Pinned Agda 2.8.0 rejects this module with [NotStrictlyPositive].

module negative_function_wrapper where
open import Agda.Builtin.Nat using (zero; suc; _+_; _*_) renaming (Nat to ℕ)
open import Agda.Builtin.Bool using (Bool; true; false)
open import Agda.Builtin.Equality using (_≡_; refl)
data ⊥ : Set where

record Fn (A B : Set) : Set where
  field
    apply : A → B

data Bad : Set where
  bad : Fn Bad ⊥ → Bad
