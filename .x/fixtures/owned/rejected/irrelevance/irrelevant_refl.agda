-- Pinned Agda 2.8.0 rejects this module with [SplitOnIrrelevant].

module irrelevant_refl where
open import Agda.Builtin.Nat using (zero; suc; _+_; _*_) renaming (Nat to ℕ)
open import Agda.Builtin.Bool using (Bool; true; false)
open import Agda.Builtin.Equality using (_≡_; refl)
open import Agda.Builtin.Sigma
data ⊥ : Set where

cast : (A B : Set) → .(A ≡ B) → A → B
cast A .A refl x = x
