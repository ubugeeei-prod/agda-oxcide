-- Pinned Agda 2.8.0 rejects this module with [UnsolvedMetaVariables].

module named_underscore_domain where
open import Agda.Builtin.Nat using (zero; suc; _+_) renaming (Nat to ℕ)
open import Agda.Builtin.Bool using (Bool; true; false)
open import Agda.Builtin.Equality using (_≡_; refl)
open import Agda.Builtin.List
data ⊥ : Set where

f : (n : _) → ℕ
f n = 0
