-- Pinned Agda 2.8.0 rejects this module with [UnequalSorts].

module level_join where

open import Agda.Primitive

narrow : (a b : Level) → Set (a ⊔ b) → Set a
narrow a b A = A
