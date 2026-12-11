-- Pinned Agda 2.8.0 rejects this module with [UnequalTerms].

module pointwise_wrong where
open import Agda.Builtin.Nat using (zero; suc; _+_; _*_) renaming (Nat to ℕ)
open import Agda.Builtin.Bool using (Bool; true; false)
open import Agda.Builtin.Equality using (_≡_; refl)
open import Agda.Builtin.Sigma
open import Agda.Builtin.Unit
data ⊥ : Set where

same : (x : ⊤) → (λ (_ : ℕ) → x) ≡ (λ _ → tt)
same x = refl

wrong : (f : ℕ → ℕ) → (λ x → f x) ≡ (λ x → f zero)
wrong f = refl
