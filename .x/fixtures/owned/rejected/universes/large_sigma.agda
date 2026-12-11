-- Pinned Agda 2.8.0 rejects this module with [ConstructorDoesNotFitInData].

module large_sigma where

data Packed : Set where
  pack : (A : Set) → A → Packed
