-- Pinned Agda 2.8.0 rejects this module with [UnequalTerms].

module implicit_wrong where
open import Agda.Builtin.Nat using (zero; suc; _+_; _*_) renaming (Nat to ℕ)
open import Agda.Builtin.Bool using (Bool; true; false)
open import Agda.Builtin.Equality using (_≡_; refl)
data ⊥ : Set where

const : {A : Set} → A → A → A
const x _ = x

wrong : const 1 2 ≡ 2
wrong = refl
