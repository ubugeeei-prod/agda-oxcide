-- Pinned Agda 2.8.0 rejects this module with [UnequalSorts].

module omega_small where

open import Agda.Primitive

every : Set₁
every = (ℓ : Level) → Set ℓ
