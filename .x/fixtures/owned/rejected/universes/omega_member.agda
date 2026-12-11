-- Pinned Agda 2.8.0 rejects this module with [ConstructorDoesNotFitInData].

module omega_member where
open import Agda.Primitive
open import Agda.Builtin.Nat using (zero; suc) renaming (Nat to ℕ)
open import Agda.Builtin.Equality using (_≡_; refl)

data Every : Set₁ where
  every : (ℓ : Level) → Set ℓ → Every
