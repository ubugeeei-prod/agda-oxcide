-- Pinned Agda 2.8.0 rejects this module with [UnequalSorts].

module level_escape where

open import Agda.Primitive

lower : {ℓ : Level} → Set ℓ → Set
lower A = A
