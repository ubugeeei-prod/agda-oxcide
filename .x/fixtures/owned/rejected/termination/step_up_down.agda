-- Pinned Agda 2.8.0 rejects this module with [TerminationIssue].

module step_up_down where
open import Agda.Builtin.Nat using (zero; suc; _+_; _*_) renaming (Nat to ℕ)
open import Agda.Builtin.Bool using (Bool; true; false)
open import Agda.Builtin.Equality using (_≡_; refl)
open import Agda.Primitive
data ⊥ : Set where

f : ℕ → ℕ
g : ℕ → ℕ
f zero = zero
f (suc n) = g (suc (suc n))
g zero = zero
g (suc zero) = zero
g (suc (suc n)) = f n
