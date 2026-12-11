-- Pinned Agda 2.8.0 rejects this module with [UnequalSorts].

module level_successor where

open import Agda.Primitive

same : (ℓ : Level) → Set ℓ → Set (lsuc ℓ)
same ℓ A = Set ℓ

wrong : (ℓ : Level) → Set ℓ
wrong ℓ = Set ℓ
