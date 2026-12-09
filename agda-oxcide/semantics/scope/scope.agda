{-# OPTIONS --safe --without-K #-}

module scope where

open import Agda.Builtin.Nat using (zero; suc; _+_) renaming (Nat to ℕ)
open import Agda.Builtin.Bool using (Bool; true; false)
open import Agda.Builtin.Equality using (_≡_; refl)

data Associativity : Set where
  left right non : Associativity

infix 4 _≤ᵇ_

_≤ᵇ_ : ℕ → ℕ → Bool
zero ≤ᵇ n = true
suc m ≤ᵇ zero = false
suc m ≤ᵇ suc n = m ≤ᵇ n

-- The least level an operator needs to appear as the right operand of an
-- infix operator at level ℓ.
right-minimum : Associativity → ℕ → ℕ
right-minimum right ℓ = ℓ
right-minimum left ℓ = suc ℓ
right-minimum non ℓ = suc ℓ

admits : (minimum level : ℕ) → Bool
admits minimum level = minimum ≤ᵇ level

≤ᵇ-refl : ∀ n → (n ≤ᵇ n) ≡ true
≤ᵇ-refl zero = refl
≤ᵇ-refl (suc n) = ≤ᵇ-refl n

suc-≰ : ∀ n → (suc n ≤ᵇ n) ≡ false
suc-≰ zero = refl
suc-≰ (suc n) = suc-≰ n

-- x ∙ y ∙ z groups to the right exactly for right-associative operators.
right-chains : ∀ ℓ → admits (right-minimum right ℓ) ℓ ≡ true
right-chains = ≤ᵇ-refl

left-stops : ∀ ℓ → admits (right-minimum left ℓ) ℓ ≡ false
left-stops = suc-≰

non-stops : ∀ ℓ → admits (right-minimum non ℓ) ℓ ≡ false
non-stops = suc-≰

-- A strictly tighter operator is always admitted as an operand.
≤ᵇ-step : ∀ ℓ k → (ℓ ≤ᵇ ℓ + k) ≡ true
≤ᵇ-step zero k = refl
≤ᵇ-step (suc ℓ) k = ≤ᵇ-step ℓ k

tighter-admitted : ∀ ℓ k → admits (right-minimum left ℓ) (suc (ℓ + k)) ≡ true
tighter-admitted = ≤ᵇ-step

-- The native resolver uses floating-point levels and backtracks over
-- candidate notations; neither is modeled here.
