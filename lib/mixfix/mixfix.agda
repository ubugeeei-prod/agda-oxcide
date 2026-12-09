{-# OPTIONS --safe --without-K #-}

module mixfix where

open import Agda.Builtin.Nat using (zero; suc; _+_) renaming (Nat to ℕ)
open import Agda.Builtin.Bool using (Bool; true; false)
open import Agda.Builtin.Equality using (_≡_; refl)

------------------------------------------------------------------------
-- Holes of an operator name

-- A name alternates holes and name parts, so n parts enclose n ∸ 1 inner
-- holes; a leading and a trailing hole are counted separately.

⌊_⌋ : Bool → ℕ
⌊ false ⌋ = 0
⌊ true ⌋ = 1

holes : (leading trailing : Bool) (parts : ℕ) → ℕ
holes l t zero = 0
holes l t (suc n) = n + ⌊ l ⌋ + ⌊ t ⌋

_ : holes true true 1 ≡ 2 -- _+_
_ = refl

_ : holes false true 3 ≡ 3 -- if_then_else_
_ = refl

_ : holes false false 2 ≡ 1 -- [_]
_ = refl

+-zero : ∀ n → n + 0 ≡ n
+-zero zero = refl
+-zero (suc n) rewrite +-zero n = refl

-- A closed operator takes exactly its inner holes.
closed-holes : ∀ n → holes false false (suc n) ≡ n
closed-holes n rewrite +-zero n | +-zero n = refl

+-one : ∀ n → n + 1 ≡ suc n
+-one zero = refl
+-one (suc n) rewrite +-one n = refl

-- An infix operator takes two more arguments than the closed operator with
-- the same parts: its two outer operands.
infix-holes : ∀ n → holes true true (suc n) ≡ suc (suc (holes false false (suc n)))
infix-holes n rewrite +-zero n | +-zero n | +-one n | +-one n = refl

------------------------------------------------------------------------
-- Operands admitted by precedence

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

≤ᵇ-step : ∀ ℓ k → (ℓ ≤ᵇ ℓ + k) ≡ true
≤ᵇ-step zero k = refl
≤ᵇ-step (suc ℓ) k = ≤ᵇ-step ℓ k

-- A strictly tighter operator is always admitted as an operand.
tighter-admitted : ∀ a ℓ k → admits (right-minimum a ℓ) (suc (ℓ + k)) ≡ true
tighter-admitted right ℓ k = ≤ᵇ-trans-suc ℓ k
  where
  ≤ᵇ-trans-suc : ∀ ℓ k → (ℓ ≤ᵇ suc (ℓ + k)) ≡ true
  ≤ᵇ-trans-suc zero k = refl
  ≤ᵇ-trans-suc (suc ℓ) k = ≤ᵇ-trans-suc ℓ k
tighter-admitted left ℓ k = ≤ᵇ-step ℓ k
tighter-admitted non ℓ k = ≤ᵇ-step ℓ k

-- Admission is monotone: a looser bound admits whatever a tighter one does.
≤ᵇ-weaken : ∀ m n → (suc m ≤ᵇ n) ≡ true → (m ≤ᵇ n) ≡ true
≤ᵇ-weaken zero n p = refl
≤ᵇ-weaken (suc m) (suc n) p = ≤ᵇ-weaken m n p

-- The native resolver uses floating-point levels and backtracks over
-- candidate notations within a step budget; neither is modeled here.
