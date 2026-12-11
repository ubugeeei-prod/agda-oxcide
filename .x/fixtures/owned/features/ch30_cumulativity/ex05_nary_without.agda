-- feature: cumulativity/nary_functions
-- expect: accept
-- Without cumulativity, the level of an N-ary function type must be
-- computed by recursion on N.
-- note: adapted from the Agda user manual (cumulativity), MIT license
module ch30_cumulativity.ex05_nary_without where

open import Agda.Primitive
open import Agda.Builtin.Nat

N-ary-level : Level → Level → Nat → Level
N-ary-level ℓ₁ ℓ₂ zero    = ℓ₂
N-ary-level ℓ₁ ℓ₂ (suc n) = ℓ₁ ⊔ N-ary-level ℓ₁ ℓ₂ n

N-ary : ∀ {ℓ₁ ℓ₂} n → Set ℓ₁ → Set ℓ₂ → Set (N-ary-level ℓ₁ ℓ₂ n)
N-ary zero    A B = B
N-ary (suc n) A B = A → N-ary n A B
