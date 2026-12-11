-- Pinned Agda 2.8.0 rejects this module with [ConstructorDoesNotFitInData].

module large_wrapper where

record Wrapper : Set where
  field
    carrier : Set
