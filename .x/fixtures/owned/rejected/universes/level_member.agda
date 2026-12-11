-- Pinned Agda 2.8.0 rejects this module with [ConstructorDoesNotFitInData].

module level_member where

open import Agda.Primitive

record Universe (ℓ : Level) : Set ℓ where
  field
    Code : Set ℓ
