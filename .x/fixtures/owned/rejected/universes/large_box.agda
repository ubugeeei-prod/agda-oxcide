-- Pinned Agda 2.8.0 rejects this module with [ConstructorDoesNotFitInData].

module large_box where

data Box : Set where
  box : Set → Box
