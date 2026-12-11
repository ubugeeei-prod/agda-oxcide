-- Pinned Agda 2.8.0 rejects this module with [TerminationIssue].

module box_loop where
open import Agda.Builtin.Nat using (zero; suc; _+_; _*_) renaming (Nat to ℕ)
open import Agda.Builtin.Bool using (Bool; true; false)
open import Agda.Builtin.Equality using (_≡_; refl)
open import Agda.Primitive
data ⊥ : Set where

record Box : Set where
  constructor box
  field
    unbox : ℕ

f : Box → ℕ
f (box zero) = zero
f (box (suc n)) = f (box (suc n))
