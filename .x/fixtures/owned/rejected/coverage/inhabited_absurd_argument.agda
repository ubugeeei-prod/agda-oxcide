-- Pinned Agda 2.8.0 rejects this module with [ShouldBeEmpty].

module inhabited_absurd_argument where
open import Agda.Builtin.Nat using (zero; suc; _+_; _*_) renaming (Nat to ℕ)
open import Agda.Builtin.Equality using (_≡_; refl)
data ⊥ : Set where

data C (n : ℕ) : Set where
  c : C n

mk : ∀ {n} d → (d ≡ n → ⊥) → C n
mk d _ = c

-- The result solves the domain to 1 ≡ 1, which is inhabited.
wrong : C 1
wrong = mk 1 (λ ())
