-- feature: cumulativity/nary_functions
-- expect: reject
-- agda-error: Set ℓ₂ != Set (ℓ₁ ⊔ ℓ₂)
-- The simple N-ary definition needs cumulativity: for `zero`, `B : Set ℓ₂`
-- is not in `Set (ℓ₁ ⊔ ℓ₂)`.
module ch30_cumulativity.ex07_nary_without_flag where

open import Agda.Primitive
open import Agda.Builtin.Nat

N-ary : ∀ {ℓ₁ ℓ₂} → Nat → Set ℓ₁ → Set ℓ₂ → Set (ℓ₁ ⊔ ℓ₂)
N-ary zero    A B = B
N-ary (suc n) A B = A → N-ary n A B
