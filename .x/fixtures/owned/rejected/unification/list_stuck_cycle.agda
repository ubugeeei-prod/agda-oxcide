-- Pinned Agda 2.8.0 rejects this module with [UnsolvedConstraints].

module list_stuck_cycle where
open import Agda.Builtin.Nat using (zero; suc; _+_; _*_) renaming (Nat to ℕ)
open import Agda.Builtin.Bool using (Bool; true; false)
open import Agda.Builtin.Equality using (_≡_; refl)
open import Agda.Primitive
data ⊥ : Set where

open import Agda.Builtin.List

tail : List ℕ → List ℕ
tail [] = []
tail (_ ∷ xs) = xs

never : (xs : List ℕ) → xs ≡ 0 ∷ tail xs → ⊥
never xs ()
