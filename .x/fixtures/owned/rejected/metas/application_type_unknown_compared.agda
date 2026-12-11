-- Pinned Agda 2.8.0 rejects this module with [UnsolvedConstraints].
module application_type_unknown_compared where

-- Comparing two applications does not determine the type of the function
-- whose type is unknown.

open import Agda.Builtin.Equality
open import Agda.Builtin.Nat

data P : Set where
  a b : P

updated : ∀ (p′ : Nat → P) p n → (∀ m → p′ m ≡ p m) → p′ n ≡ p n
updated p′ p n r = r n
