-- Pinned Agda 2.8.0 rejects this module with [TerminationIssue].

module type_loop where
open import Agda.Builtin.Nat using (zero; suc; _+_; _*_) renaming (Nat to ℕ)
open import Agda.Builtin.Bool using (Bool; true; false)
open import Agda.Builtin.Equality using (_≡_; refl)
open import Agda.Primitive
data ⊥ : Set where

F : ℕ → Set
F zero = ℕ
F (suc n) = F (suc n) → ℕ
