{-# OPTIONS --cumulativity #-}
-- feature: cumulativity/nary_functions
-- expect: accept
-- With cumulativity, the N-ary function type can always use the highest
-- level, `ℓ₁ ⊔ ℓ₂`.
-- note: adapted from the Agda user manual (cumulativity), MIT license
module ch30_cumulativity.ex06_nary_cumulative where

open import Agda.Primitive
open import Agda.Builtin.Nat

private variable
  ℓ ℓ₁ ℓ₂ : Level
  A B : Set ℓ
  n : Nat

data Vec (A : Set ℓ) : Nat → Set ℓ where
  []  : Vec A 0
  _∷_ : A → Vec A n → Vec A (suc n)

N-ary : Nat → Set ℓ₁ → Set ℓ₂ → Set (ℓ₁ ⊔ ℓ₂)
N-ary zero    A B = B
N-ary (suc n) A B = A → N-ary n A B

curryⁿ : (Vec A n → B) → N-ary n A B
curryⁿ {n = zero}  f = f []
curryⁿ {n = suc n} f = λ x → curryⁿ λ xs → f (x ∷ xs)

_$ⁿ_ : N-ary n A B → (Vec A n → B)
f $ⁿ []       = f
f $ⁿ (x ∷ xs) = f x $ⁿ xs

∀ⁿ : ∀ {A : Set ℓ₁} n → N-ary n A (Set ℓ₂) → Set (ℓ₁ ⊔ ℓ₂)
∀ⁿ zero    P = P
∀ⁿ (suc n) P = ∀ x → ∀ⁿ n (P x)
