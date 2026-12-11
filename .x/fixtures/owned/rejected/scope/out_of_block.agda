-- Pinned Agda 2.8.0 rejects this module with [NotInScope].

module out_of_block where
open import Agda.Builtin.Nat using (zero; suc; _+_; _*_) renaming (Nat to ℕ)
open import Agda.Builtin.Bool using (Bool; true; false)
open import Agda.Builtin.Equality using (_≡_; refl)
data ⊥ : Set where

f : ℕ → ℕ
f n = helper n
  where
    helper : ℕ → ℕ
    helper m = m

wrong : ℕ
wrong = helper 0
