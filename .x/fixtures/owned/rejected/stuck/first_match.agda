-- Pinned Agda 2.8.0 rejects this module with [UnequalTerms].

module first_match where
open import Agda.Builtin.Nat using (zero; suc; _+_; _*_) renaming (Nat to ℕ)
open import Agda.Builtin.Bool using (Bool; true; false)
open import Agda.Builtin.Equality using (_≡_; refl)
data ⊥ : Set where

f : Bool → Bool → Bool
f true  _    = true
f _     true = false
f false false = false

wrong : (b : Bool) → f b true ≡ false
wrong b = refl
