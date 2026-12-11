-- Pinned Agda 2.8.0 rejects this module with [UnequalSorts].

module shape_level where

open import Agda.Primitive

data Lift (ℓ : Level) (A : Set) : Set ℓ where
  lift : A → Lift ℓ A

wrong : Set
wrong = Lift (lsuc lzero) Set
