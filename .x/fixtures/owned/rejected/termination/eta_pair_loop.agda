-- Pinned Agda 2.8.0 rejects this module with [TerminationIssue].

module eta_pair_loop where
open import Agda.Builtin.Nat using (zero; suc; _+_; _*_) renaming (Nat to ℕ)
open import Agda.Builtin.Bool using (Bool; true; false)
open import Agda.Builtin.Equality using (_≡_; refl)
open import Agda.Builtin.List using (List; []; _∷_)
open import Agda.Builtin.Sigma
data ⊥ : Set where

f : Σ ℕ (λ _ → ℕ) → ℕ
f p = f (fst p , snd p)
