-- Pinned Agda 2.8.0 rejects this module with [CoverageIssue].

module helper_gap where
open import Agda.Builtin.Nat using (zero; suc; _+_; _*_) renaming (Nat to ℕ)
open import Agda.Builtin.Bool using (Bool; true; false)
open import Agda.Builtin.Equality using (_≡_; refl)
open import Agda.Builtin.Sigma
data ⊥ : Set where

f : Bool → ℕ
f b = g b
  where
    g : Bool → ℕ
    g false = 1
